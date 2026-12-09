/// macOS privacy permissions (TCC). Reading never prompts; only `request(_:)` may show a system dialog.
@MainActor
public protocol PermissionService: AnyObject {

    /// This process's own reads for `permission`. macOS answers them once per process, so they are current only at
    /// launch (.ai/research/permissions.md).
    func probeInProcess(_ permission: Permission) -> PermissionProbe
    /// Every permission read now by a fresh process; `completion` runs on the main thread, with no probes when the
    /// read failed.
    func probeLive(_ completion: @escaping @MainActor ([PermissionProbe]) -> Void)
    /// Shows the system prompt (macOS shows it only while the app has no entry in the list); the grant arrives later.
    func request(_ permission: Permission)
    /// Opens System Settings → Privacy & Security at the permission's list.
    func openSettings(_ permission: Permission)
}
