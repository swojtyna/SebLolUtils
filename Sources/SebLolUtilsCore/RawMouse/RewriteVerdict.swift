/// Answer of `RewriteConflictDetector` for one more rewrite of a device.
public enum RewriteVerdict: Equatable, Sendable {

    /// Allowed, and no other rewrite of this device is in the window.
    case firstInWindow
    case allowed
    /// Too many rewrites in the window: another tool is fighting us.
    case conflict
}
