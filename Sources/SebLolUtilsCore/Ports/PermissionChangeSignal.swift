/// Tells the app that a permission may have changed (tccd posts `com.apple.tcc.access.changed` after every write;
/// System Settings posts `com.apple.accessibility.api` when the Accessibility list changes). Only a hint to start a live
/// read: the reads stay the source of truth.
@MainActor
public protocol PermissionChangeSignal: AnyObject {

    /// Delivered on the main thread, a moment after the change so the reads see it.
    var onSignal: (() -> Void)? { get set }
}
