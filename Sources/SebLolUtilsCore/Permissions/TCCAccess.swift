/// What the HID access check answers (System adapter, for listening to events = Input Monitoring and for posting
/// events = listed under Accessibility). It asks macOS each time, so it follows System Settings while the app runs,
/// unlike `AXIsProcessTrusted` and the `CGPreflight…` checks, which keep a per-process answer.
public enum TCCAccess: String, Equatable, Sendable {

    case granted
    /// Turned off, or an entry for an older build of the app (System Settings shows it on, macOS refuses it).
    case denied
    /// No entry in the list yet (never asked, or removed with "–").
    case unknown
}
