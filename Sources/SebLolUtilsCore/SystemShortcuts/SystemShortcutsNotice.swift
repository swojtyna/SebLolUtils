/// One-time line after launch recovery.
public enum SystemShortcutsNotice: Equatable, Sendable {

    case restoredAfterCrash
    case corruptRecordMovedAside
}
