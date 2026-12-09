/// What launch recovery found in a feature's journal.
public enum JournalRecoveryResult<Record: JournalRecord>: Equatable, Sendable {

    /// No record, or one that must not be acted on (another boot for `.boot`, any for `.process`); it was cleared.
    case nothing
    /// The record was unreadable and was moved aside; nothing may be written from it.
    case corruptMovedAside
    /// Give this back (only where the system still holds what the feature wrote).
    case restore(Record)
}
