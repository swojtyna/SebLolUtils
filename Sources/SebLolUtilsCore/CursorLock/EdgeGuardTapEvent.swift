/// What the edge guard's event tap reports to the main thread.
public enum EdgeGuardTapEvent: Equatable, Sendable {

    /// macOS disabled the tap (timeout or user input); the adapter already re-enabled it once.
    case disabled
    /// The left mouse button went up (ends a deferred engage).
    case leftMouseUp
}
