/// Write-ahead journal of the hot keys this app turned off, saved before every disable call.
///
/// Boot scope: the runtime state outlives a crash of this app but not the login session, so a record from another
/// boot is cleared without calls. A logout within the same boot is safe too: restore calls only for hot keys still off
/// that the user's saved setting wants on.
public struct SystemShortcutsRecord: JournalRecord {

    public static let currentVersion = 1
    public static let scope = RecoveryScope.boot

    public var version: Int
    public var bootSessionID: String
    /// Sorted.
    public var disabledHotKeys: [Int]

    public init(bootSessionID: String, disabledHotKeys: Set<Int>) {
        version = Self.currentVersion
        self.bootSessionID = bootSessionID
        self.disabledHotKeys = disabledHotKeys.sorted()
    }
}
