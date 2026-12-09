/// One-time message about Hot Corners' launch recovery.
public enum HotCornersNotice: Equatable, Sendable {

    /// The journal from an earlier run was found and the corners were given back.
    case restoredAfterCrash
    /// The journal could not be read; it was moved aside and nothing was written.
    case corruptRecordMovedAside
}
