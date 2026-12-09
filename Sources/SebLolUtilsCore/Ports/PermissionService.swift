/// macOS privacy permissions (TCC). Reading a status never prompts; only `request(_:)` may show a system dialog.
@MainActor
public protocol PermissionService: AnyObject {

    func status(_ permission: Permission) -> PermissionStatus
    /// Shows the system prompt where macOS offers one; the grant arrives later (poll `status(_:)`).
    func request(_ permission: Permission)
    /// Opens System Settings → Privacy & Security at the permission's list.
    func openSettings(_ permission: Permission)
}
