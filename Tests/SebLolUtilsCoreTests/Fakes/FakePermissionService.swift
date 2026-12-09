import SebLolUtilsCore

/// macOS as the app sees it: `grantedAtLaunch` is what this process read when it started (its reads never change),
/// `granted` what System Settings says now (a fresh process reads it). Live reads answer at once unless
/// `holdsLiveReads` is set; then `answerLiveReads()` answers them.
final class FakePermissionService: PermissionService {

    var granted: Set<Permission>
    var grantedAtLaunch: Set<Permission>
    /// Not in System Settings' list at all (never asked, or removed with "–").
    var noEntry: Set<Permission> = []
    var holdsLiveReads = false
    private(set) var statusReads: [Permission] = []
    private(set) var liveReads = 0
    private(set) var requests: [Permission] = []
    private(set) var openedSettings: [Permission] = []
    private var heldLiveReads: [@MainActor ([PermissionProbe]) -> Void] = []

    /// Granted at launch and now.
    init(granted: Set<Permission> = []) {
        self.granted = granted
        grantedAtLaunch = granted
    }

    func answerLiveReads() {
        let held = heldLiveReads
        heldLiveReads = []
        held.forEach { $0(probes(granted)) }
    }

    /// Answers the held reads as a failed read (no probes).
    func answerLiveReadsWithNothing() {
        let held = heldLiveReads
        heldLiveReads = []
        held.forEach { $0([]) }
    }

    func probeInProcess(_ permission: Permission) -> PermissionProbe {
        statusReads.append(permission)
        return probe(permission, granted: grantedAtLaunch.contains(permission))
    }

    func probeLive(_ completion: @escaping @MainActor ([PermissionProbe]) -> Void) {
        liveReads += 1
        if holdsLiveReads {
            heldLiveReads.append(completion)
        } else {
            completion(probes(granted))
        }
    }

    func request(_ permission: Permission) {
        requests.append(permission)
    }

    func openSettings(_ permission: Permission) {
        openedSettings.append(permission)
    }
}

// MARK: - Private

private extension FakePermissionService {

    func probes(_ granted: Set<Permission>) -> [PermissionProbe] {
        Permission.allCases.map { probe($0, granted: granted.contains($0)) }
    }

    func probe(_ permission: Permission, granted: Bool) -> PermissionProbe {
        let access: TCCAccess = granted ? .granted : noEntry.contains(permission) ? .unknown : .denied
        return switch permission {
        case .accessibility:
            .accessibility(isProcessTrusted: granted, postEventAccess: access)
        case .inputMonitoring:
            .inputMonitoring(listenEventAccess: access)
        }
    }
}
