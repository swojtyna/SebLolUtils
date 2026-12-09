import SebLolUtilsCore

/// A minimal persistent-scope journal record for generic journal tests.
struct TestJournalRecord: JournalRecord {

    static let currentVersion = 1
    static let scope = RecoveryScope.persistent

    var version = Self.currentVersion
    var bootSessionID: String
    var value: Int
}
