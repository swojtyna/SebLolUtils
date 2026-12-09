import AppKit
import SebLolUtilsCore

/// Size and hot spot of `cursor`'s image, in points.
func cursorShape(_ cursor: NSCursor) -> CursorShape {
    CursorShape(
        width: cursor.image.size.width,
        height: cursor.image.size.height,
        hotSpotX: cursor.hotSpot.x,
        hotSpotY: cursor.hotSpot.y,
    )
}
