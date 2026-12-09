/// WindowServer symbolic hot keys (`CGSIsSymbolicHotKeyEnabled` / `CGSSetSymbolicHotKeyEnabled`, private). The
/// runtime enabled state lives until logout and outlives this process; the user's own setting stays in
/// `com.apple.symbolichotkeys`, which this port only reads.
@MainActor
public protocol SymbolicHotKeyService: AnyObject {

    /// Runtime state right now.
    func isEnabled(_ hotKey: Int) -> Bool
    /// Throws when WindowServer reports an error; the hot key is then assumed unchanged.
    func setEnabled(_ enabled: Bool, hotKey: Int) throws
    /// The user's saved setting (System Settings → Keyboard Shortcuts); a hot key missing there is enabled.
    func savedEnabled(_ hotKey: Int) -> Bool
}
