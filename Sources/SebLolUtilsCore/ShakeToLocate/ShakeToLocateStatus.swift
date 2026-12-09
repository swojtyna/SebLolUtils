/// What Shake to Locate is doing right now.
public enum ShakeToLocateStatus: Equatable, Sendable {

    /// The private symbols are missing on this macOS.
    case unavailable
    /// Not changing anything.
    case idle
    /// Shake is off; the original is journaled.
    case active
    /// The user already turned shake off: nothing to do, nothing to restore.
    case alreadyOff
    /// The preference holds a value of an unexpected type: left alone.
    case unrecognizedSetting
    /// The journal could not be written or the call had no effect; waits for Try Again or the next match.
    case applyFailed
    /// No durable place for the journal (Application Support unavailable): nothing is changed.
    case noJournal
    /// Shake could not be turned back on; the journal is kept.
    case restorePending
}
