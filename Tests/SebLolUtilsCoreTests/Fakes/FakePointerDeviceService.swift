import SebLolUtilsCore

/// Working in-memory pointer devices: `values[id] == nil` means unreadable.
final class FakePointerDeviceService: PointerDeviceService {

    // MARK: - Properties

    var devices: [PointerDevice]
    var values: [PointerDeviceID: Int32?]
    var system: Int32?
    var failWrites: Set<PointerDeviceID> = []
    /// Writes that land but report failure (the read-back saw a stale value).
    var misreportWrites: Set<PointerDeviceID> = []
    var onEvent: ((PointerDeviceEvent) -> Void)?
    private(set) var writes: [FakeCall] = []
    private let log: FakeCallLog

    // MARK: - Lifecycle

    init(
        devices: [PointerDevice] = [],
        values: [PointerDeviceID: Int32?] = [:],
        system: Int32? = nil,
        log: FakeCallLog = FakeCallLog(),
    ) {
        self.devices = devices
        self.values = values
        self.system = system
        self.log = log
    }

    // MARK: - PointerDeviceService

    func currentDevices() -> [PointerDevice] {
        devices
    }

    func acceleration(of id: PointerDeviceID) -> Int32? {
        values[id].flatMap { $0 }
    }

    func setAcceleration(_ value: Int32, of id: PointerDeviceID) -> Bool {
        let call = FakeCall.write(value, id)
        writes.append(call)
        log.append(call)
        guard !failWrites.contains(id) else {
            return false
        }
        values[id] = value
        return !misreportWrites.contains(id)
    }

    func systemAcceleration() -> Int32? {
        system
    }

    // MARK: - Public

    func emit(_ event: PointerDeviceEvent) {
        onEvent?(event)
    }
}
