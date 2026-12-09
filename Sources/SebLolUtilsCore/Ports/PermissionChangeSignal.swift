/// Tells the app that a permission may have changed (macOS posts `com.apple.accessibility.api` when the
/// Accessibility list changes). Only a hint to re-read: the reads stay the source of truth, and polling goes on.
@MainActor
public protocol PermissionChangeSignal: AnyObject {

    /// Delivered on the main thread, a moment after the change so the reads see it.
    var onSignal: (() -> Void)? { get set }
}
