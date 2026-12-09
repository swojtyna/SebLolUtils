/// Every device this app wrote -1 to during this boot (registry ids are unique within a boot), with its last entry,
/// and which of them are not yet confirmed restored. A device whose held entry was dropped (`.removed`, missed scans)
/// but which comes back at -1 is still ours to restore (ADR-006). Devices dropped after missed scans stay in the
/// recovery record until restored, so a crash meanwhile cannot strand them at -1.
public struct WriteLedger: Equatable, Sendable {

    private var entries: [PointerDeviceID: HeldDevice] = [:]
    private var unrestored: Set<PointerDeviceID> = []
    private var recorded: Set<PointerDeviceID> = []

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    /// The last entry written for `id`, restored or not.
    public func entry(for id: PointerDeviceID) -> HeldDevice? {
        entries[id]
    }

    /// The entry is held and -1 is (about to be) written.
    public mutating func wrote(_ entry: HeldDevice) {
        entries[entry.deviceID] = entry
        unrestored.insert(entry.deviceID)
        recorded.remove(entry.deviceID)
    }

    /// A held entry changed without a write (conflict revert): a later re-adopt uses this value.
    public mutating func update(_ entry: HeldDevice) {
        guard entries[entry.deviceID] != nil else {
            return
        }
        entries[entry.deviceID] = entry
    }

    /// Restored, or the device reads a value that is no longer ours: nothing left to give back.
    public mutating func settled(_ id: PointerDeviceID) {
        unrestored.remove(id)
        recorded.remove(id)
    }

    /// The held entry was dropped while the device may still be at -1. `keepInRecord` when absence is only inferred
    /// (missed scans); a `.removed` event means the service is gone, so the record does not need it.
    public mutating func lostTrack(of id: PointerDeviceID, keepInRecord: Bool) {
        if keepInRecord, unrestored.contains(id) {
            recorded.insert(id)
        } else {
            recorded.remove(id)
        }
    }

    /// Present devices with no held entry that may still be at -1 because of this app, in `present` order.
    public func awaitingRestore(present: [PointerDeviceID], held: Set<PointerDeviceID>) -> [HeldDevice] {
        present.filter { unrestored.contains($0) && !held.contains($0) }.compactMap { entries[$0] }
    }

    /// Entries the recovery record keeps besides the held ones, by registry id.
    public func recordedEntries(excluding held: Set<PointerDeviceID>) -> [HeldDevice] {
        recorded.subtracting(held).compactMap { entries[$0] }.sorted { $0.registryID < $1.registryID }
    }
}
