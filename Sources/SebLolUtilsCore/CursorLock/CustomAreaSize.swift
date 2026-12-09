/// A valid width × height in points from the "Custom…" dialog.
public struct CustomAreaSize: Equatable, Sendable {

    public let width: Double
    public let height: Double

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }
}
