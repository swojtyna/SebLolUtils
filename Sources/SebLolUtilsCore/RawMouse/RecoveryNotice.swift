/// One-time message about launch recovery, shown in the menu until the app clears it.
public enum RecoveryNotice: Equatable, Sendable {

    /// A record from this boot was found and the pointer settings were given back.
    case restoredAfterCrash
    /// The record could not be read; it was moved aside and nothing was written.
    case corruptRecordMovedAside
}
