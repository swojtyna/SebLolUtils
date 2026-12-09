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

    /// `kVK_ANSI_A` (Carbon `Events.h`): the physical A key position.
    static let keyCodeA: CGKeyCode = 0x00

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    /// The key-down and key-up `pressA()` posts, built but not posted; nil when macOS refuses to create them.
    static func keyEvents(source: CGEventSource?) -> [CGEvent]? {
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: keyCodeA, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: keyCodeA, keyDown: false)
        else {
            return nil
        }
        down.flags = []
        up.flags = []
        return [down, up]
    }

    // MARK: - KeyPoster

    public func pressA() -> Bool {
        guard CGPreflightPostEventAccess(),
              let events = Self.keyEvents(source: CGEventSource(stateID: .hidSystemState))
        else {
            return false
        }
        events.forEach { $0.post(tap: .cgSessionEventTap) }
        return true
    }
}
