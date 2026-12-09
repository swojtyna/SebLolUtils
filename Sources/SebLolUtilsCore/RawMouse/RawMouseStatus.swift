/// What the Raw Mouse feature is doing, as shown in the menu.
public enum RawMouseStatus: Equatable, Sendable {

    case off
    case waitingForGame
    case active(deviceCount: Int)
    case conflict(deviceName: String, suspectedApps: [String])
    case writeFailed
    case restorePending
}

// MARK: - Lifecycle

public extension RawMouseStatus {

    /// Pure derivation from the controller's state. `conflict` names the first device we stopped rewriting.
    init(
        isEnabled: Bool,
        isDesired: Bool,
        heldCount: Int,
        holdFailed: Bool,
        conflict: (deviceName: String, suspectedApps: [String])?,
    ) {
        if !isDesired, heldCount > 0 {
            self = .restorePending
        } else if !isEnabled {
            self = .off
        } else if !isDesired {
            self = .waitingForGame
        } else if holdFailed {
            self = .writeFailed
        } else if let conflict {
            self = .conflict(deviceName: conflict.deviceName, suspectedApps: conflict.suspectedApps)
        } else {
            self = .active(deviceCount: heldCount)
        }
    }
}
