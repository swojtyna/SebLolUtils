/// Launch recovery (raw-mouse.md §3.3): reads the record once and hands the controller its starting state.
/// A record from another boot is cleared without HID writes; a corrupt one is moved aside, never guessed from.
/// Raw Mouse's view of the generic `JournalRecovery` (`RecoveryRecord.scope == .boot`).
@MainActor
public struct LaunchRecovery {

    private let recovery: JournalRecovery<RecoveryRecord>

    // MARK: - Lifecycle

    public init(store: any RecoveryStore, bootSessionID: String, logger: any LogSink) {
        recovery = JournalRecovery(
            journal: store,
            bootSessionID: bootSessionID,
            logger: logger,
            featureName: "Raw Mouse",
        )
    }

    // MARK: - Public

    public func load() -> LaunchRecoveryResult {
        switch recovery.load() {
        case .nothing:
            .nothing
        case .corruptMovedAside:
            .corruptMovedAside
        case .restore(let record):
            record.devices.isEmpty ? .nothing : .held(record.devices)
        }
    }
}
