import SebLolUtilsCore

/// A journal whose saves always fail (full disk, permissions).
final class UnwritableJournal<Record: JournalRecord>: Journal {

    func load() -> JournalLoadResult<Record> {
        .none
    }

    func save(_ record: Record) throws {
        throw FakeError.saveFailed
    }

    func clear() throws {}

    func moveCorruptAside() throws {}
}
