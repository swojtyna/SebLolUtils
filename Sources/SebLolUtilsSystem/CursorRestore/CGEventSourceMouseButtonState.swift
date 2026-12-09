import CoreGraphics
import SebLolUtilsCore

/// `MouseButtonState` over `CGEventSourceButtonState` (combined session state, no permission needed): left, right,
/// middle and up to five extra buttons.
public final class CGEventSourceMouseButtonState: MouseButtonState {

    static let buttonCount: UInt32 = 8

    // MARK: - Lifecycle

    public init() {}

    // MARK: - MouseButtonState

    public var isAnyButtonDown: Bool {
        (0..<Self.buttonCount).contains { number in
            CGMouseButton(rawValue: number).map { CGEventSource.buttonState(.combinedSessionState, button: $0) }
                ?? false
        }
    }
}
