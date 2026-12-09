import AppKit
import SebLolUtilsCore

/// `CursorProbe` over public AppKit: `NSCursor.currentSystem` (the cursor on screen, set by any app; no permission
/// needed, ~70 µs a call) and `NSCursor.arrow` as the reference. On macOS 26 both report the arrow as 28×40 pt with
/// hot spot (5, 5). No private SkyLight calls.
public final class AppKitCursorProbe: CursorProbe {

    public let arrowShape: CursorShape

    // MARK: - Lifecycle

    public init() {
        arrowShape = cursorShape(NSCursor.arrow)
    }

    // MARK: - CursorProbe

    public func currentShape() -> CursorShape? {
        NSCursor.currentSystem.map(cursorShape)
    }
}
