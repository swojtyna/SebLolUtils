/// "Shake mouse pointer to locate" (Accessibility → Display → Pointer). Implemented with the private SkyLight call
/// `SLSPackagesDisableFindCursor`, which writes the global preference and pushes it to WindowServer at once.
@MainActor
public protocol FindCursorService: AnyObject {

    /// The private symbols resolved. When false the feature makes no calls.
    var isAvailable: Bool { get }

    func preference() -> FindCursorPreference
    /// Writes the preference as a Bool and applies it to the running session immediately.
    func setDisabled(_ disabled: Bool)
    /// Deletes the preference (back to Apple's default). Call after `setDisabled(false)`, which applies the runtime state.
    func removePreference()
}
