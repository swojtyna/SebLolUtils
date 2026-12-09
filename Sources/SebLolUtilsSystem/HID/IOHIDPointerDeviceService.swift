import CoreFoundation
import Foundation
import IOKit
import IOKit.hid
import SebLolUtilsCore

/// `PointerDeviceService` over the public HID simple client (no entitlements, no private symbols).
///
/// The client is owned for the whole lifetime of this object: `IOHIDServiceClient`s die with their client.
/// Device add/remove comes from IOKit notifications on `IOHIDEventService` followed by a re-enumeration diff
/// (the HID event system publishes a service a moment after IOKit does, so the diff is repeated shortly after);
/// if IOKit notifications are unavailable, the device list is diffed every 2 s instead. Events arrive on main.
public final class IOHIDPointerDeviceService: PointerDeviceService {

    // MARK: - Properties

    public var onEvent: ((PointerDeviceEvent) -> Void)?
    private let client: IOHIDEventSystemClient
    private let fallbackTimer: any RepeatingTimer
    private let log: (any LogSink)?
    private var services: [PointerDeviceID: (service: IOHIDServiceClient, device: PointerDevice)] = [:]
    private var knownDevices: [PointerDevice] = []
    private var watcher: IOKitServiceWatcher?

    // MARK: - Lifecycle

    public init(fallbackTimer: any RepeatingTimer = DispatchRepeatingTimer(), log: (any LogSink)? = nil) {
        client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
        self.fallbackTimer = fallbackTimer
        self.log = log
        knownDevices = enumerate()
        startObserving()
    }

    // MARK: - PointerDeviceService

    public func currentDevices() -> [PointerDevice] {
        enumerate()
    }

    public func acceleration(of id: PointerDeviceID) -> Int32? {
        guard let entry = entry(for: id) else { return nil }
        let key = entry.device.accelerationKey as CFString
        return accelerationValue(IOHIDServiceClientCopyProperty(entry.service, key))
    }

    public func setAcceleration(_ value: Int32, of id: PointerDeviceID) -> Bool {
        guard let entry = entry(for: id) else { return false }
        let key = entry.device.accelerationKey as CFString
        // NSNumber(value:) is required: bridging an Int32 literal `as CFNumber` traps.
        guard IOHIDServiceClientSetProperty(entry.service, key, NSNumber(value: value)) else { return false }
        return accelerationValue(IOHIDServiceClientCopyProperty(entry.service, key)) == value
    }

    /// The user's value: `IOHIDSystem` registry `HIDParameters`, then the simple client's global property, then
    /// `com.apple.mouse.scaling` converted to 16.16. All three are reads without side effects.
    public func systemAcceleration() -> Int32? {
        accelerationFromHIDParameters(Self.registryHIDParameters())
            ?? accelerationValue(IOHIDEventSystemClientCopyProperty(client, Constants.mouseAccelerationKey))
            ?? accelerationFromScaling(
                CFPreferencesCopyAppValue(Constants.scalingKey, kCFPreferencesAnyApplication),
            )
    }
}

// MARK: - Private

private extension IOHIDPointerDeviceService {

    enum Constants {
        static let mouseAccelerationKey = "HIDMouseAcceleration" as CFString
        static let scalingKey = "com.apple.mouse.scaling" as CFString
        static let watchedClass = "IOHIDEventService"
        // Usage keys are cached in the client; the others are a round trip to the HID server (~0.05 ms each for
        // HIDPointerAccelerationType), so they are read only for services with the mouse usage.
        static let usageKeys = ["PrimaryUsagePage", "PrimaryUsage"]
        static let detailKeys = ["HIDPointerAccelerationType", "Product", "VendorID", "ProductID"]
        static let settleDelays: [TimeInterval] = [0.5, 2]
        static let pollInterval: TimeInterval = 2
    }

    func startObserving() {
        watcher = IOKitServiceWatcher(className: Constants.watchedClass) { [weak self] in
            self?.serviceSetChanged()
        }
        guard watcher == nil else { return }
        log?.log(.error, "IOKit notifications unavailable; polling HID devices every 2 s")
        fallbackTimer.start(every: Constants.pollInterval) { [weak self] in
            self?.diffAndEmit()
        }
    }

    func serviceSetChanged() {
        diffAndEmit()
        for delay in Constants.settleDelays {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                MainActor.assumeIsolated { self?.diffAndEmit() }
            }
        }
    }

    func diffAndEmit() {
        let devices = enumerate()
        let events = pointerDeviceChanges(from: knownDevices, to: devices)
        knownDevices = devices
        for event in events {
            onEvent?(event)
        }
    }

    func entry(for id: PointerDeviceID) -> (service: IOHIDServiceClient, device: PointerDevice)? {
        if let entry = services[id] {
            return entry
        }
        _ = enumerate()
        return services[id]
    }

    /// Re-reads the service list and refreshes the id → service cache. Does not emit events.
    @discardableResult
    func enumerate() -> [PointerDevice] {
        var fresh: [PointerDeviceID: (service: IOHIDServiceClient, device: PointerDevice)] = [:]
        var devices: [PointerDevice] = []
        for service in copyServices() {
            guard
                let registryID = numericValue(IOHIDServiceClientGetRegistryID(service))?.uint64Value,
                let device = mousePointerDevice(registryID: registryID, properties: snapshot(of: service))
            else { continue }
            fresh[device.id] = (service, device)
            devices.append(device)
        }
        services = fresh
        return devices
    }

    func copyServices() -> [IOHIDServiceClient] {
        guard let array = IOHIDEventSystemClientCopyServices(client) else { return [] }
        return (0..<CFArrayGetCount(array)).compactMap { index in
            CFArrayGetValueAtIndex(array, index).map {
                Unmanaged<IOHIDServiceClient>.fromOpaque($0).takeUnretainedValue()
            }
        }
    }

    func snapshot(of service: IOHIDServiceClient) -> [String: Any] {
        var properties: [String: Any] = [:]
        for key in Constants.usageKeys {
            properties[key] = IOHIDServiceClientCopyProperty(service, key as CFString)
        }
        guard intValue(properties["PrimaryUsagePage"]) == 1, intValue(properties["PrimaryUsage"]) == 2 else {
            return properties
        }
        for key in Constants.detailKeys {
            properties[key] = IOHIDServiceClientCopyProperty(service, key as CFString)
        }
        return properties
    }

    static func registryHIDParameters() -> Any? {
        let entry = IORegistryEntryFromPath(kIOMainPortDefault, "IOService:/IOResources/IOHIDSystem")
        guard entry != 0 else { return nil }
        defer { IOObjectRelease(entry) }
        return IORegistryEntryCreateCFProperty(entry, "HIDParameters" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue()
    }
}
