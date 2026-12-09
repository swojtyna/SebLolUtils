import SebLolUtilsCore

final class InMemoryRecoveryStore: RecoveryStore {

    // MARK: - Properties

    var stored: RecoveryLoadResult
    var failSaves = false
    /// Runs inside `clear()`, to check what happened before it.
    var onClear: (() -> Void)?
    private(set) var operations: [FakeCall] = []
    private let log: FakeCallLog

    // MARK: - Lifecycle

    init(stored: RecoveryLoadResult = .none, log: FakeCallLog = FakeCallLog()) {
        self.stored = stored
        self.log = log
    }

    // MARK: - RecoveryStore

    func load() -> RecoveryLoadResult {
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

private extension InMemoryRecoveryStore {

    func note(_ call: FakeCall) {
        operations.append(call)
        log.append(call)
    }
}
