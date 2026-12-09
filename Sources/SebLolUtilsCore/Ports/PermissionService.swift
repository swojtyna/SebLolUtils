/// macOS privacy permissions (TCC). Reading never prompts; only `request(_:)` may show a system dialog.
@MainActor
public protocol PermissionService: AnyObject {

    /// The raw answers of every macOS check for `permission`, read now.
    func probe(_ permission: Permission) -> PermissionProbe
    /// Shows the system prompt where macOS offers one; the grant arrives later (poll `probe(_:)`).
    func request(_ permission: Permission)
    /// Opens System Settings → Privacy & Security at the permission's list.
    func openSettings(_ permission: Permission)
}
