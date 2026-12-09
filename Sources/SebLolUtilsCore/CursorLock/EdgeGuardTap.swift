/// A listen-only event tap on its own thread that warps the cursor back to the clamp when an event shows it outside.
/// It never modifies, drops or posts events and never detaches the cursor from the mouse.
@MainActor
public protocol EdgeGuardTap: AnyObject {

    /// Delivered on the main thread.
    var onEvent: ((EdgeGuardTapEvent) -> Void)? { get set }
    var isRunning: Bool { get }

    /// Creates the tap and its thread. false when macOS refuses (no Input Monitoring grant, or tap creation failed).
    func start() -> Bool
    /// Removes the clamp, disables and invalidates the tap, ends the thread.
    func stop()
    /// nil = only listen, never warp.
    func setClamp(_ clamp: LockClamp?)
    /// Re-enables the tap if macOS disabled it (its callback only runs while events still arrive).
    func revive()
}
