import ApplicationServices
import CoreGraphics
import SebLolUtilsCore

/// `KeyPoster` over public CoreGraphics: one "A" key-down and key-up, no modifiers, posted to the login session
/// (`kCGSessionEventTap`). Checks Accessibility first without prompting; the host asks for it when the feature is
/// turned on. The only place in the app that creates input events (ADR-022).
public final class CGEventKeyPoster: KeyPoster {

    /// `kVK_ANSI_A` (Carbon `Events.h`): the physical A key position.
    static let keyCodeA: CGKeyCode = 0x00

    // MARK: - Lifecycle

    public init() {}

    // MARK: - KeyPoster

    public func pressA() -> Bool {
        guard AXIsProcessTrusted() else {
            return false
        }
        let source = CGEventSource(stateID: .hidSystemState)
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: Self.keyCodeA, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: Self.keyCodeA, keyDown: false)
        else {
            return false
        }
        down.flags = []
        up.flags = []
        down.post(tap: .cgSessionEventTap)
        up.post(tap: .cgSessionEventTap)
        return true
    }
}
