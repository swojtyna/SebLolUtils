/// Journal entry written before shake is turned off: what the preference was. The SkyLight call persists the
/// preference (it survives quit, crash, logout and reboot), so the scope is `.persistent`.
public struct ShakeToLocateRecord: JournalRecord {

    public static let currentVersion = 1
    public static let scope = RecoveryScope.persistent

    public let version: Int
    public let bootSessionID: String
    /// `.absent` or `.enabled`; the feature changes nothing otherwise.
    public let original: FindCursorPreference

    public init(version: Int = Self.currentVersion, bootSessionID: String, original: FindCursorPreference) {
        self.version = version
        self.bootSessionID = bootSessionID
        self.original = original
    }
}
