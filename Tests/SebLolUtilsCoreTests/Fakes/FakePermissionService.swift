import SebLolUtilsCore

final class FakePermissionService: PermissionService {

    var granted: Set<Permission>
    private(set) var statusReads: [Permission] = []
    private(set) var requests: [Permission] = []
    private(set) var openedSettings: [Permission] = []

    init(granted: Set<Permission> = []) {
        self.granted = granted
    }

    func status(_ permission: Permission) -> PermissionStatus {
        statusReads.append(permission)
        return granted.contains(permission) ? .granted : .denied
    }

    func request(_ permission: Permission) {
        requests.append(permission)
    }

    func openSettings(_ permission: Permission) {
        openedSettings.append(permission)
    }
}
