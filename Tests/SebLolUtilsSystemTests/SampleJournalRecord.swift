import SebLolUtilsCore

/// A persistent-scope record for generic `JSONFileJournal` tests.
struct SampleJournalRecord: JournalRecord {

    static let currentVersion = 2
    static let scope = RecoveryScope.persistent

    var version = Self.currentVersion
    var bootSessionID: String
    var corner: Int
}
