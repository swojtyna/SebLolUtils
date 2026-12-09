import SebLolUtilsCore

/// Shows whatever cursor the test puts on screen.
final class FakeCursorProbe: CursorProbe {

    /// The arrow as measured on macOS 26 through `NSCursor.currentSystem`: 28×40 pt, hot spot (5, 5).
    static let arrow = CursorShape(width: 28, height: 40, hotSpotX: 5, hotSpotY: 5)
    /// A large square sprite with its hot spot near the corner, like the League cursor.
    static let league = CursorShape(width: 64, height: 64, hotSpotX: 4, hotSpotY: 4)

    let arrowShape = arrow
    var shape: CursorShape?
    private(set) var reads = 0

    func currentShape() -> CursorShape? {
        reads += 1
        return shape
    }
}
