/// One toggle of the app (Raw Mouse, Cursor Lock, …), driven by `FeatureHost`.
///
/// Rules: one folder per feature with its own ports and journal; no access to other features or AppKit; status
/// changes reported through `onChange`; a missing permission is handled by the host (the feature just sees
/// `isDesired == false`); every change to the system is given back on `shutdown()`, when the context stops wanting
/// it, and after a crash on the next `launch(_:)`.
@MainActor
public protocol Feature: AnyObject {

    var descriptor: FeatureDescriptor { get }
    /// Set by the host. Call it after anything `presentation(for:)` or `diagnostics()` shows has changed.
    var onChange: (() -> Void)? { get set }

    /// Crash recovery from the feature's journal, once, before any `reconcile(_:)` and regardless of the toggle.
    /// `context` is the starting state, so a recovered change the context still wants can be kept.
    func launch(_ context: FeatureContext)
    /// Idempotent: a second call with the same context changes nothing.
    func reconcile(_ context: FeatureContext)
    func perform(_ command: FeatureCommand)
    /// Pure over the feature's status and `context`.
    func presentation(for context: FeatureContext) -> FeaturePresentation
    /// Lines for Copy Diagnostic Info. No personal data (device names, paths, serials).
    func diagnostics() -> [String]
    /// Synchronous restore on quit; a failed restore stays in the journal for the next launch.
    func shutdown()
}
