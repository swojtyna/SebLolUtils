/// Asks macOS not to end the app without `applicationWillTerminate` (sudden and automatic termination) while
/// pointer settings are changed, so quit, logout and shutdown always run the restore.
@MainActor
public protocol TerminationGuard: AnyObject {

    /// Called on change only: false while devices are held, true once nothing is held.
    func setSuddenTerminationAllowed(_ allowed: Bool)
}
