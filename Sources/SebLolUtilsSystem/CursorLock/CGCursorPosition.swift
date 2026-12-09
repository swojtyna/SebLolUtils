import CoreGraphics
import SebLolUtilsCore

/// `CursorPosition` over CoreGraphics: button state and location of the combined session (reading them needs no
/// permission and creates no event), and the input-preserving `warpCursor(to:)`.
public final class CGCursorPosition: CursorPosition {

    // MARK: - Lifecycle

    public init() {}

    // MARK: - CursorPosition

    public var isLeftButtonDown: Bool {
        CGEventSource.buttonState(.combinedSessionState, button: .left)
    }

    public var location: ScreenPoint? {
        CGEvent(source: nil).map { ScreenPoint(x: $0.location.x, y: $0.location.y) }
    }

    public func warp(to point: ScreenPoint) {
        warpCursor(to: CGPoint(x: point.x, y: point.y))
    }
}
