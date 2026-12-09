/// Raw Mouse's crash journal on the generic `Journal` with boot scope (raw-mouse.md §3). `load()` is launch recovery
/// (§3.3): a record from another boot is cleared without HID writes, a corrupt one moved aside, never guessed from.
/// `write(_:)` saves the held entries before every HID write (write-ahead), or clears the record when nothing is held.
/// The file is `raw-mouse-recovery.json` with `RecoveryRecord` v1, unchanged since v0.1.
@MainActor
public struct RawMouseJournal {

    /// v0.1's file name; records written by v0.1 are recovered without a migration.
    public static let fileName = "raw-mouse-recovery.json"

    private let journal: any Journal<RecoveryRecord>
    private let bootSessionID: String
    private let clock: any WallClock
    private let logger: any LogSink

    // MARK: - Lifecycle

    public init(
        journal: any Journal<RecoveryRecord>,
        bootSessionID: String,
        clock: any WallClock,
        logger: any LogSink,
    ) {
        self.journal = journal
        self.bootSessionID = bootSessionID
        self.clock = clock
        self.logger = logger
    }

    // MARK: - Public

    public func load() -> LaunchRecoveryResult {
        let recovery = JournalRecovery(
            journal: journal,
            bootSessionID: bootSessionID,
            logger: logger,
            featureName: "Raw Mouse",
        )
        switch recovery.load() {
        case .nothing:
            return .nothing
        case .corruptMovedAside:
            return .corruptMovedAside
        case .restore(let record):
            return record.devices.isEmpty ? .nothing : .held(record.devices)
        }
    }

    /// Returns false when the journal failed (the failure is logged).
    @discardableResult
    public func write(_ entries: [HeldDevice]) -> Bool {
        do {
            if entries.isEmpty {
                try journal.clear()
            } else {
                try journal.save(RecoveryRecord(bootSessionID: bootSessionID, updatedAt: clock.now, devices: entries))
            }
            return true
        } catch {
            logger.log(.error, "Raw Mouse: could not save or clear the recovery record")
            return false
        }
    }
}
