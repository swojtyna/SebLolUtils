/// Where a fixed-size lock area sits on its display.
public enum LockAnchor: Codable, Equatable, Sendable {

    case centered
    /// Top-left corner, in points from the display's top-left corner.
    case offset(x: Double, y: Double)
}
