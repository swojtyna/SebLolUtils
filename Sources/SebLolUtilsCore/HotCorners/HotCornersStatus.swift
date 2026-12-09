/// What Hot Corners is doing, for the menu and diagnostics.
public enum HotCornersStatus: Equatable, Sendable {

    case off
    /// Enabled; applies when the match client starts.
    case waitingForGame
    /// Given back on request (Restore Now) until League quits.
    case paused
    /// Disabled `count` corners for this game run (0 = none had an action).
    case active(count: Int)
    /// A configuration profile controls the corners; nothing written.
    case managed
    /// Could not save the journal or write the corners; the user's corners are unchanged.
    case applyFailed
    /// The originals could not be written back; they stay in the journal.
    case restorePending
}
