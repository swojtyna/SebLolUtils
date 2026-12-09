import AppKit
import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Cursor Restore: reading a cursor's shape")
@MainActor
struct CursorShapeTests {

    @Test("Size and hot spot come from the cursor image, in points")
    func readsSizeAndHotSpot() {
        let cursor = NSCursor(image: NSImage(size: NSSize(width: 28, height: 40)), hotSpot: NSPoint(x: 5, y: 6))

        let shape = cursorShape(cursor)

        #expect(shape == CursorShape(width: 28, height: 40, hotSpotX: 5, hotSpotY: 6))
    }
}
