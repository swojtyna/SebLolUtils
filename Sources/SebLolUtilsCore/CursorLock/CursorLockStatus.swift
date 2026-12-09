/// What Cursor Lock is doing, for the menu and diagnostics.
public enum CursorLockStatus: Equatable, Sendable {

    case off
    /// On, no frontmost match (or asleep, session switched, quitting).
    case waitingForGame
    /// On, Input Monitoring not granted yet.
    case needsPermission
    /// In a match, but no game window found yet (loading screen) or no display.
    case noWindow
    /// A press that started outside the area is still held (e.g. dragging the title bar).
    case deferred
    case locked(LockArea)
    /// macOS refused the event tap; retried on every poll and by "Try Again".
    case tapFailed
}
