/// One on-screen window as the window server reports it (no title, so no Screen Recording permission).
public struct WindowEntry: Equatable, Sendable {

    public let pid: Int32
    /// Points, global top-left coordinates.
    public let bounds: ScreenRect
    public let layer: Int
    public let alpha: Double

    public init(pid: Int32, bounds: ScreenRect, layer: Int, alpha: Double) {
        self.pid = pid
        self.bounds = bounds
        self.layer = layer
        self.alpha = alpha
    }
}
