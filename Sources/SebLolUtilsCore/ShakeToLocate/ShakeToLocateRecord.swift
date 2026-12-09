import Foundation

/// Journal entry written before shake is turned off: what the preference was. The SkyLight call persists the
/// preference (it survives quit, crash, logout and reboot), so the scope is `.persistent`.
public struct ShakeToLocateRecord: JournalRecord {

    public static let currentVersion = 1
    public static let scope = RecoveryScope.persistent

    public let version: Int
    public let bootSessionID: String
    /// `.absent` or `.enabled`; the feature changes nothing otherwise.
    public let original: FindCursorPreference
    /// When shake was turned off. A record older than a week is not restored (the user may have turned shake off
    /// themselves since, which writes the same value). nil in records of older app versions: restored as before.
    public let savedAt: Date?

    public init(
        version: Int = Self.currentVersion,
        bootSessionID: String,
        original: FindCursorPreference,
        savedAt: Date? = nil,
    ) {
        self.version = version
        self.bootSessionID = bootSessionID
        self.original = original
        self.savedAt = savedAt
    }
}
