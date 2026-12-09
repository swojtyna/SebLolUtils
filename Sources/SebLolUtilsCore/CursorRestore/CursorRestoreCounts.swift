/// Counters for Copy Diagnostic Info. Numbers only, no personal data.
public struct CursorRestoreCounts: Equatable, Sendable {

    /// Switches from the League cursor to the arrow.
    public var flips = 0
    /// "A" presses sent (including ones macOS refused).
    public var presses = 0
    /// Presses after which the League cursor came back.
    public var restored = 0
    /// Presses that did not bring it back, or that macOS refused.
    public var failures = 0
    /// Presses macOS refused to post.
    public var postFailures = 0
    /// Polls that waited because a mouse button was held.
    public var heldButtonWaits = 0
    /// Polls that waited for the 5 s cooldown.
    public var cooldownWaits = 0

    public init() {}
}
