import SebLolUtilsCore

/// In-memory `Journal` for any record type; records its operations.
final class FakeJournal<Record: JournalRecord>: Journal {

    enum Operation: Equatable {

        case save(Record)
        case clear
        case moveCorruptAside
    }

    var stored: JournalLoadResult<Record>
    var failClear = false
    private(set) var operations: [Operation] = []

    init(stored: JournalLoadResult<Record> = .none) {
        self.stored = stored
    }

    func load() -> JournalLoadResult<Record> {
        stored
    }

    func save(_ record: Record) throws {
        operations.append(.save(record))
        stored = .record(record)
    }

    func clear() throws {
        operations.append(.clear)
        guard !failClear else {
            throw FakeError.saveFailed
        }
        stored = .none
    }

    func moveCorruptAside() throws {
        operations.append(.moveCorruptAside)
        stored = .none
    }
}
