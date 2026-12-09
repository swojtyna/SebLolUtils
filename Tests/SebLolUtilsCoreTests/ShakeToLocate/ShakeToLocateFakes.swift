import SebLolUtilsCore

/// The fakes one Shake to Locate test needs, wired together: the service sees whether the journal holds a record.
@MainActor
final class ShakeToLocateFakes {

    static let boot = "boot-1"

    let service: FakeFindCursorService
    let journal: FakeJournal<ShakeToLocateRecord>
    let termination = SpyTerminationGuard()
    let logger = SpyLogSink()

    init(
        stored: FindCursorPreference = .enabled,
        isAvailable: Bool = true,
        journal: JournalLoadResult<ShakeToLocateRecord> = .none,
    ) {
        service = FakeFindCursorService(stored: stored, isAvailable: isAvailable)
        let fakeJournal = FakeJournal(stored: journal)
        self.journal = fakeJournal
        service.journalHasRecord = {
            if case .record = fakeJournal.stored {
                return true
            }
            return false
        }
    }

    // MARK: - Public

    static func record(_ original: FindCursorPreference, boot: String = boot) -> ShakeToLocateRecord {
        ShakeToLocateRecord(bootSessionID: boot, original: original)
    }

    var savedRecords: [ShakeToLocateRecord] {
        journal.operations.compactMap {
            if case .save(let record) = $0 {
                return record
            }
            return nil
        }
    }

    var hasRecord: Bool {
        service.journalHasRecord()
    }
}
