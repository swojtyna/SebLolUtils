import SebLolUtilsCore

final class FakePermissionService: PermissionService {

    var granted: Set<Permission>
    /// Granted in System Settings, usable only after a relaunch.
    var needsRelaunch: Set<Permission> = []
    private(set) var statusReads: [Permission] = []
    private(set) var requests: [Permission] = []
    private(set) var openedSettings: [Permission] = []

    init(granted: Set<Permission> = []) {
        self.granted = granted
    }

    func status(_ permission: Permission) -> PermissionStatus {
        statusReads.append(permission)
        if granted.contains(permission) {
            return .granted
        }
        return needsRelaunch.contains(permission) ? .needsRelaunch : .denied
    }

    func request(_ permission: Permission) {
        requests.append(permission)
    }

    func openSettings(_ permission: Permission) {
        openedSettings.append(permission)
    }
}
