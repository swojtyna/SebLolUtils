/// Writes the held entries to the recovery record (write-ahead, raw-mouse.md §3), or clears it when nothing is held.
@MainActor
public struct RecoveryRecordWriter {

    private let store: any RecoveryStore
    private let bootSessionID: String
    private let clock: any WallClock
    private let logger: any LogSink

    // MARK: - Lifecycle

    public init(store: any RecoveryStore, bootSessionID: String, clock: any WallClock, logger: any LogSink) {
        self.store = store
        self.bootSessionID = bootSessionID
        self.clock = clock
        self.logger = logger
    }

    // MARK: - Public

    /// Returns false when the store failed (the failure is logged).
    @discardableResult
    public func write(_ entries: [HeldDevice]) -> Bool {
        do {
            if entries.isEmpty {
                try store.clear()
            } else {
                try store.save(RecoveryRecord(bootSessionID: bootSessionID, updatedAt: clock.now, devices: entries))
            }
            return true
        } catch {
            logger.log(.error, "Raw Mouse: could not save or clear the recovery record")
            return false
        }
    }
}
