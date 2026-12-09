/// What the lock area is made of.
public enum LockAreaKind: Codable, Equatable, Sendable {

    /// The detected game window (default).
    case gameWindow
    case wholeDisplay
    /// A fixed size in points, clamped to the display.
    case size(width: Double, height: Double, anchor: LockAnchor)
}
