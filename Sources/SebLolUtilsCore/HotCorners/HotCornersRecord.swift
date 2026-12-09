/// Hot Corners' crash journal: the originals of every corner the feature disabled. Persistent scope, because the Dock
/// preferences survive a reboot.
public struct HotCornersRecord: JournalRecord {

    public static let currentVersion = 1
    public static let scope = RecoveryScope.persistent

    public let version: Int
    public let bootSessionID: String
    public let originals: [HotCornerOriginal]

    public init(bootSessionID: String, originals: [HotCornerOriginal], version: Int = Self.currentVersion) {
        self.version = version
        self.bootSessionID = bootSessionID
        self.originals = originals
    }
}
