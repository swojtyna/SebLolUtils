/// Where a resolved lock area came from.
public enum LockAreaSource: Equatable, Sendable {

    case gameWindow(WindowMode)
    case wholeDisplay
    case size(LockAnchor)
}
