/// One macOS answer for a permission (the HID access check, and Core's verdict from several reads). macOS answers each
/// read once per process, so a running app sees the state of its launch; a fresh process sees the current state.
public enum TCCAccess: String, Equatable, Sendable {

    case granted
    /// Turned off, or an entry for an older build of the app (System Settings shows it on, macOS refuses it).
    case denied
    /// No entry in the list yet (never asked, or removed with "–"). Only then does macOS show its prompt.
    case unknown
}
