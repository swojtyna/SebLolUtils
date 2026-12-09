/// What a menu item does when clicked. `AppController.perform(_:)` maps each case to the host or a service.
public enum MenuAction: Equatable, Sendable {

    /// Flip the feature's toggle (the user's wish).
    case toggle(FeatureID)
    case feature(FeatureID, FeatureCommand)
    /// Open System Settings at the permission an enabled feature waits for.
    case grantPermission(Permission)
    /// Restore everything, quit and start again: a permission granted while running takes effect only then.
    case relaunch
    case toggleLaunchAtLogin
    case openLoginItemsSettings
    case copyDiagnostics
    case about
    case quit
}
