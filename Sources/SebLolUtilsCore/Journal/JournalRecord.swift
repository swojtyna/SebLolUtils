/// A feature's crash journal entry, written before every system write (write-ahead). One file per feature.
public protocol JournalRecord: Codable, Equatable, Sendable {

    /// Records with another version are treated as corrupt, never guessed from.
    static var currentVersion: Int { get }
    static var scope: RecoveryScope { get }

    var version: Int { get }
    var bootSessionID: String { get }
}
