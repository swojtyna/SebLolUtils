/// One-time line about what launch recovery of a system-setting feature did (Hot Corners, Shake to Locate, System
/// Shortcuts). Each feature's menu text words it for its own setting.
public enum SystemSettingNotice: Equatable, Sendable {

    /// The journal from an earlier run was found and the setting was given back.
    case restoredAfterCrash
    /// The setting was put back in the preferences only (e.g. the private call is gone); it applies at the next login.
    case restoredAtNextLogin
    /// The journal was too old to trust (the user may have made the same change since): dropped, nothing written.
    case staleRecordDropped
    /// The journal could not be read; it was moved aside and nothing was written.
    case corruptRecordMovedAside
}
