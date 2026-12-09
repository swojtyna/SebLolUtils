/// A point in global screen coordinates (points, origin at the top-left of the main display, y down), as the window
/// server and event taps use them. Core's own type: CoreGraphics stays in the System module.
public struct ScreenPoint: Equatable, Sendable {

    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}
