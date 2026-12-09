/// Sends one synthetic key press to the login session. Used only by Cursor Restore (ADR-022, the single exception to
/// rule 2). Needs the Accessibility permission.
@MainActor
public protocol KeyPoster: AnyObject {

    /// One "A" key-down followed by its key-up. Returns false when macOS refused to create or post the events.
    func pressA() -> Bool
}
