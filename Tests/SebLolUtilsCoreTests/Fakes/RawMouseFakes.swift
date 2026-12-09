import Foundation
import SebLolUtilsCore

/// The fakes a `RawMouseController` test needs, sharing one call log. Default: mouse M1 at 98304, system 98304,
/// game not running, boot "boot-1", empty journal. The test creates it and passes `environment` to its makeSUT.
final class RawMouseFakes {

    static let systemValue: Int32 = 98_304
    static let m1 = PointerDevice(id: PointerDeviceID(registryID: 1), name: "Mouse 1")
    static let m2 = PointerDevice(id: PointerDeviceID(registryID: 2), name: "Mouse 2")

    // MARK: - Properties

    let log = FakeCallLog()
    let devices: FakePointerDeviceService
    let game: FakeGameMonitor
    let system: FakeSystemEvents
    let journal: FakeRawMouseJournal
    let clock = FakeClock()
    let timer = FakeTimer()
    let logger = SpyLogSink()
    let termination = SpyTerminationGuard()

    var environment: RawMouseEnvironment {
        RawMouseEnvironment(
            devices: devices,
            game: game,
            system: system,
            journal: journal,
            clock: clock,
            timer: timer,
            termination: termination,
            logger: logger,
        )
    }

    /// Devices in the stored record, or [] when nothing is stored.
    var recorded: [HeldDevice] {
        guard case .record(let record) = journal.stored else {
            return []
        }
        return record.devices
    }

    // MARK: - Lifecycle

    init(
        mice: KeyValuePairs<PointerDevice, Int32?> = [m1: systemValue],
        system systemValue: Int32? = systemValue,
        game: GameState = .notRunning,
        stored: JournalLoadResult<RecoveryRecord> = .none,
    ) {
        devices = FakePointerDeviceService(
            devices: mice.map(\.key),
            values: Dictionary(uniqueKeysWithValues: mice.map { ($0.key.id, $0.value) }),
            system: systemValue,
            log: log,
        )
        self.game = FakeGameMonitor(state: game)
        system = FakeSystemEvents()
        journal = FakeRawMouseJournal(stored: stored, log: log)
    }

    // MARK: - Public

    static func entry(_ device: PointerDevice, original: Int32, global: Int32? = systemValue) -> HeldDevice {
        HeldDevice(
            registryID: device.id.registryID,
            key: device.accelerationKey,
            original: original,
            globalAtCapture: global,
        )
    }

    static func record(_ entries: [HeldDevice], boot: String = "boot-1") -> JournalLoadResult<RecoveryRecord> {
        let updatedAt = Date(timeIntervalSinceReferenceDate: 0)
        return .record(RecoveryRecord(bootSessionID: boot, updatedAt: updatedAt, devices: entries))
    }

    /// Routes game changes to `controller`, as the app's `AppController` does.
    func routeGameChanges(to controller: RawMouseController) {
        game.onChange = { [weak controller] _ in controller?.gameChanged() }
    }

    /// HID writes made while `action` runs.
    func writes(during action: () -> Void) -> [FakeCall] {
        let count = devices.writes.count
        action()
        return Array(devices.writes.dropFirst(count))
    }

    /// Journal operations and HID writes, in order, made while `action` runs.
    func calls(during action: () -> Void) -> [FakeCall] {
        let count = log.calls.count
        action()
        return Array(log.calls.dropFirst(count))
    }

    /// Another program writes the device without going through the controller.
    func externalWrite(_ value: Int32?, to device: PointerDevice) {
        devices.values[device.id] = value
    }

    func plug(_ device: PointerDevice, value: Int32) {
        devices.devices.append(device)
        devices.values[device.id] = value
        devices.emit(.added(device))
    }

    func unplug(_ device: PointerDevice) {
        devices.devices.removeAll { $0.id == device.id }
        devices.values[device.id] = nil
        devices.emit(.removed(device.id))
    }
}
