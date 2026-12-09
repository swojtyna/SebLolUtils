import SebLolUtilsCore

final class FakeRawMouseJournal: Journal {

    // MARK: - Properties

    var stored: JournalLoadResult<RecoveryRecord>
    var failSaves = false
    /// Runs inside `clear()`, to check what happened before it.
    var onClear: (() -> Void)?
    private(set) var operations: [FakeCall] = []
    private let log: FakeCallLog

    // MARK: - Lifecycle

    init(stored: JournalLoadResult<RecoveryRecord> = .none, log: FakeCallLog = FakeCallLog()) {
        self.stored = stored
        self.log = log
    }

    // MARK: - Journal

    func load() -> JournalLoadResult<RecoveryRecord> {
        stored
    }

    func save(_ record: RecoveryRecord) throws {
        note(.save(record))
        guard !failSaves else {
            throw FakeError.saveFailed
        }
        stored = .record(record)
    }

    func clear() throws {
        onClear?()
        note(.clear)
        stored = .none
    }

    func moveCorruptAside() throws {
        note(.moveCorruptAside)
        stored = .none
    }
}

// MARK: - Private

private extension FakeRawMouseJournal {

    func note(_ call: FakeCall) {
        operations.append(call)
        log.append(call)
    }
}
