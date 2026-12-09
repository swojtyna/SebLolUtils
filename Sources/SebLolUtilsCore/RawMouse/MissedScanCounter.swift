/// Decides when a held device is gone without a `.removed` event: only after it is missing from `limit` scans in a
/// row. An empty scan (enumeration failed, HID still settling after wake) is unknown and counts for nothing.
public struct MissedScanCounter: Equatable, Sendable {

    public static let limit = 3

    private var misses: [PointerDeviceID: Int] = [:]

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    /// Counts one scan for every `tracked` device and returns those that are now gone.
    public mutating func record(scan present: Set<PointerDeviceID>, tracked: [PointerDeviceID]) -> [PointerDeviceID] {
        guard !present.isEmpty else {
            return []
        }
        var counted: [PointerDeviceID: Int] = [:]
        for id in tracked where !present.contains(id) {
            counted[id] = (misses[id] ?? 0) + 1
        }
        misses = counted.filter { $0.value < Self.limit }
        return tracked.filter { (counted[$0] ?? 0) >= Self.limit }
    }

    public mutating func forget(_ id: PointerDeviceID) {
        misses[id] = nil
    }
}
