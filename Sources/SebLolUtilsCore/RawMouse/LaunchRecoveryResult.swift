/// What launch recovery found in the record.
public enum LaunchRecoveryResult: Equatable, Sendable {

    /// No record, an empty one, or one from an earlier boot (cleared without writes).
    case nothing
    /// The record was unreadable and was moved aside; nothing may be written from it.
    case corruptMovedAside
    /// Entries from this boot: the controller starts with them as held state.
    case held([HeldDevice])
}
