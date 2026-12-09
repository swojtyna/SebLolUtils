/// What Hot Corners is doing, for the menu and diagnostics.
public enum HotCornersStatus: Equatable, Sendable {

    case off
    /// Enabled; applies when League (client or match) starts.
    case waitingForGame
    /// Enabled during a match that is frontmost: applies once the match is not in front (ADR-024).
    case applyDeferred
    /// Given back on request (Restore Now) until League quits.
    case paused
    /// Disabled `count` corners for this League session (0 = none had an action).
    case active(count: Int)
    /// `count` corners wait to be given back until the match is not in front (ADR-024).
    case restoreDeferred(count: Int)
    /// No durable place for the journal (Application Support unavailable): nothing written.
    case noJournal
    /// A configuration profile controls the corners; nothing written.
    case managed
    /// Could not save the journal or write the corners; the user's corners are unchanged.
    case applyFailed
    /// The originals could not be written back; they stay in the journal.
    case restorePending
}
