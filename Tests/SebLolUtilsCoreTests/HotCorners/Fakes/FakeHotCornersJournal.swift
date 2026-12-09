import SebLolUtilsCore

/// In-memory Hot Corners journal whose save can fail.
final class FakeHotCornersJournal: Journal {

    var stored: JournalLoadResult<HotCornersRecord>
    var failSave = false
    private(set) var saves = 0

    init(stored: JournalLoadResult<HotCornersRecord> = .none) {
        self.stored = stored
    }

    func load() -> JournalLoadResult<HotCornersRecord> {
        stored
    }

    func save(_ record: HotCornersRecord) throws {
        guard !failSave else {
            throw FakeError.saveFailed
        }
        saves += 1
        stored = .record(record)
    }

    func clear() throws {
        stored = .none
    }

    func moveCorruptAside() throws {
        stored = .none
    }
}
