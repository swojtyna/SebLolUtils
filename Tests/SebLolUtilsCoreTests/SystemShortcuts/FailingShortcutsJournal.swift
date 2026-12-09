import SebLolUtilsCore

/// A journal whose saves always fail.
final class FailingShortcutsJournal: Journal {

    func load() -> JournalLoadResult<SystemShortcutsRecord> {
        .none
    }

    func save(_ record: SystemShortcutsRecord) throws {
        throw FakeError.saveFailed
    }

    func clear() throws {}

    func moveCorruptAside() throws {}
}
