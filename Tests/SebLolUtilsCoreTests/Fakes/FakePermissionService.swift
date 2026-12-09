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

    /// A probe whose `status` is granted, needs relaunch or denied, as the sets say.
    func probe(_ permission: Permission) -> PermissionProbe {
        statusReads.append(permission)
        let isGranted = granted.contains(permission)
        let isPending = needsRelaunch.contains(permission)
        switch permission {
        case .accessibility:
            return .accessibility(
                postEventAccess: isGranted || isPending ? .granted : .denied,
                isProcessTrusted: isGranted || isPending,
                canPostEvents: isGranted,
            )
        case .inputMonitoring:
            return .inputMonitoring(listenEventAccess: isGranted ? .granted : .denied, canListenEvents: isGranted)
        }
    }

    func request(_ permission: Permission) {
        requests.append(permission)
    }

    func openSettings(_ permission: Permission) {
        openedSettings.append(permission)
    }
}
