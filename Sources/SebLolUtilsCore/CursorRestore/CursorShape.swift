/// Size and hot spot of a cursor image, in points. Enough to tell the macOS arrow from the League sprite without
/// looking at pixels.
public struct CursorShape: Equatable, Sendable {

    public let width: Double
    public let height: Double
    public let hotSpotX: Double
    public let hotSpotY: Double

    public init(width: Double, height: Double, hotSpotX: Double, hotSpotY: Double) {
        self.width = width
        self.height = height
        self.hotSpotX = hotSpotX
        self.hotSpotY = hotSpotY
    }
}
