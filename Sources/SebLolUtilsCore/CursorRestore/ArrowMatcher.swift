/// Tells whether a cursor on screen is the macOS arrow. Compares proportions (aspect ratio and relative hot spot), so
/// an arrow enlarged by the Pointer size setting still matches, while the League sprite (other shape, other hot spot)
/// does not.
public enum ArrowMatcher {

    /// Relative tolerance for aspect ratio and hot spot position (sizes are whole points, so rounding stays well under).
    public static let tolerance = 0.03

    // MARK: - Public

    public static func isArrow(_ shape: CursorShape, arrow: CursorShape) -> Bool {
        guard shape.width > 0, shape.height > 0, arrow.width > 0, arrow.height > 0 else {
            return false
        }
        let aspect = (shape.width / shape.height) / (arrow.width / arrow.height)
        return abs(aspect - 1) <= tolerance
            && abs(shape.hotSpotX / shape.width - arrow.hotSpotX / arrow.width) <= tolerance
            && abs(shape.hotSpotY / shape.height - arrow.hotSpotY / arrow.height) <= tolerance
    }
}
