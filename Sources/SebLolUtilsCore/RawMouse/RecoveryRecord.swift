import Foundation

/// Persisted before every HID write so that a crash can be undone on the next launch.
public struct RecoveryRecord: JournalRecord {

    public static let currentVersion = 1
    /// HID acceleration is reset by a reboot.
    public static let scope = RecoveryScope.boot

    public var version: Int
    public var bootSessionID: String
    public var updatedAt: Date
    public var target: Int32
    public var devices: [HeldDevice]

    public init(
        version: Int = Self.currentVersion,
        bootSessionID: String,
        updatedAt: Date,
        target: Int32 = -1,
        devices: [HeldDevice],
    ) {
        self.version = version
        self.bootSessionID = bootSessionID
        self.updatedAt = updatedAt
        self.target = target
        self.devices = devices
    }
}
