/// What the Raw Mouse feature is doing, as shown in the menu.
public enum RawMouseStatus: Equatable, Sendable {

    case off
    case waitingForGame
    case active(deviceCount: Int)
    case conflict(deviceName: String, suspectedApps: [String])
    case writeFailed
    case restorePending
}
