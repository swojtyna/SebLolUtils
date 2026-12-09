/// Generic launch recovery: reads a feature's journal once and applies the record's `RecoveryScope`. A corrupt record
/// is moved aside, never guessed from.
@MainActor
public struct JournalRecovery<Record: JournalRecord> {

    private let journal: any Journal<Record>
    private let scope: RecoveryScope
    private let bootSessionID: String
    private let logger: any LogSink
    private let featureName: String

    // MARK: - Lifecycle

    /// - Parameter featureName: prefix for log lines, e.g. "Raw Mouse".
    public init(
        journal: any Journal<Record>,
        scope: RecoveryScope = Record.scope,
        bootSessionID: String,
        logger: any LogSink,
        featureName: String,
    ) {
        self.journal = journal
        self.scope = scope
        self.bootSessionID = bootSessionID
        self.logger = logger
        self.featureName = featureName
    }

    // MARK: - Public

    public func load() -> JournalRecoveryResult<Record> {
        switch journal.load() {
        case .none:
            return .nothing
        case .corrupt:
            attempt("move corrupt recovery record aside") { try journal.moveCorruptAside() }
            return .corruptMovedAside
        case .record(let record):
            return recover(record)
        }
    }
}

// MARK: - Private

private extension JournalRecovery {

    func recover(_ record: Record) -> JournalRecoveryResult<Record> {
        switch scope {
        case .persistent:
            return .restore(record)
        case .boot where record.bootSessionID == bootSessionID:
            return .restore(record)
        case .boot:
            attempt("clear recovery record from an earlier boot") { try journal.clear() }
            return .nothing
        case .process:
            attempt("clear a recovery record its process took along") { try journal.clear() }
            return .nothing
        }
    }

    func attempt(_ what: String, _ operation: () throws -> Void) {
        do {
            try operation()
        } catch {
            logger.log(.error, "\(featureName): could not \(what)")
        }
    }
}
