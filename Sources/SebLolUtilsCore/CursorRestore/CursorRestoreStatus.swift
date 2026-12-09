/// What Cursor Restore is doing right now.
public enum CursorRestoreStatus: Equatable, Sendable {

    /// Not watching: off, no permission, or the match isn't frontmost.
    case idle
    /// Polling the cursor while the match is frontmost.
    case watching
    /// Too many presses in a row did not bring the League cursor back; waits for Try Again or the next match.
    case stopped
}
