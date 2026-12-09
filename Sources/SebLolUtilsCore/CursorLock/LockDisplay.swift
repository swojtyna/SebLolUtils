/// A connected display.
public struct LockDisplay: Equatable, Sendable {

    /// Stable across reconnects (CGDisplay UUID); never hard-coded.
    public let id: String
    /// Points, global top-left coordinates.
    public let bounds: ScreenRect
    /// Pixels per point.
    public let scale: Double
    /// For the menu only; never logged or put into diagnostics.
    public let name: String

    public init(id: String, bounds: ScreenRect, scale: Double, name: String) {
        self.id = id
        self.bounds = bounds
        self.scale = scale
        self.name = name
    }

    // MARK: - Public

    /// Pixels per point from the display mode's pixel width; 1 without a mode or for an empty display.
    public static func scale(pixelWidth: Double?, pointWidth: Double) -> Double {
        guard let pixelWidth, pointWidth > 0 else {
            return 1
        }
        return pixelWidth / pointWidth
    }
}
