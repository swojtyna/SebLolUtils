/// What `ConflictTracker` says about one more rewrite of a held device.
public enum ConflictOutcome: Equatable, Sendable {

    /// Adopt the new value and write -1 again.
    case rewrite
    /// Another writer keeps changing the device: stop rewriting it and keep `revertTo` (the entry as it was before
    /// the rewrites in the window, so a flapping value never becomes the original), when known.
    case stop(revertTo: HeldDevice?)
}
