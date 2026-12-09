import CoreGraphics
import SebLolUtilsCore

/// `KeyPoster` over public CoreGraphics: one key-down and key-up at the A key position, no modifiers, posted to the
/// login session (`kCGSessionEventTap`). Checks post-event access first (`CGPreflightPostEventAccess`, the grant macOS
/// lists under Accessibility) without prompting; the host asks for it when the feature is turned on. The only place in
/// the app that creates input events (ADR-022).
///
/// `kVK_ANSI_A` is a key *position*, not a character: on AZERTY it is the Q key, and if attack-move is rebound in the
/// game the press does whatever that key is bound to. The enable alert says so.
public final class CGEventKeyPoster: KeyPoster {

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    /// The events for `stroke` (`KeyStroke.pressA`, pinned by a pure Core test); nil when macOS refuses to create one.
    static func keyEvents(_ stroke: KeyStroke, source: CGEventSource?) -> [CGEvent]? {
        var events: [CGEvent] = []
        for isDown in stroke.phases {
            let keyCode = CGKeyCode(stroke.keyCode)
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: isDown) else {
                return nil
            }
            event.flags = CGEventFlags(rawValue: stroke.flags)
            events.append(event)
        }
        return events
    }

    // MARK: - KeyPoster

    public func pressA() -> Bool {
        guard CGPreflightPostEventAccess(),
              let events = Self.keyEvents(.pressA, source: CGEventSource(stateID: .hidSystemState))
        else {
            return false
        }
        events.forEach { $0.post(tap: .cgSessionEventTap) }
        return true
    }
}
