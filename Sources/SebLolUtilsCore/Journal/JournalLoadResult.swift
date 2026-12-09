public enum JournalLoadResult<Record: JournalRecord>: Equatable, Sendable {

    case none
    case record(Record)
    /// Unreadable or of an unknown version. Stays until `Journal.moveCorruptAside()`.
    case corrupt
}
