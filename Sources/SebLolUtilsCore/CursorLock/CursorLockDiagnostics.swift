/// Cursor Lock's lines for Copy Diagnostic Info. No display names (ADR-009).
public struct CursorLockDiagnostics: Equatable, Sendable {

    public let isEnabled: Bool
    public let status: CursorLockStatus
    public let setting: LockAreaSetting
    public let window: DetectedWindow?
    public let displayCount: Int
    public let isTapRunning: Bool

    public init(
        isEnabled: Bool,
        status: CursorLockStatus,
        setting: LockAreaSetting,
        window: DetectedWindow?,
        displayCount: Int,
        isTapRunning: Bool,
    ) {
        self.isEnabled = isEnabled
        self.status = status
        self.setting = setting
        self.window = window
        self.displayCount = displayCount
        self.isTapRunning = isTapRunning
    }

    // MARK: - Public

    public var lines: [String] {
        [
            "Cursor Lock: \(isEnabled ? "on" : "off"), \(statusText), tap \(isTapRunning ? "running" : "stopped")",
            "Cursor Lock area: \(settingText), game window \(windowText), displays \(displayCount)",
        ]
    }
}

// MARK: - Private

private extension CursorLockDiagnostics {

    var statusText: String {
        switch status {
        case .off:
            "off"
        case .waitingForGame:
            "waiting for match"
        case .needsPermission:
            "needs Input Monitoring"
        case .noWindow:
            "no game window"
        case .deferred:
            "deferred"
        case .locked(let area):
            "locked \(Int(area.rect.width))x\(Int(area.rect.height))\(area.isClampedToDisplay ? " (fitted)" : "")"
        case .tapFailed:
            "tap failed"
        }
    }

    var settingText: String {
        let preset = LockAreaPreset.matching(setting).id
        return setting.displayID == nil ? preset : preset + " on a chosen display"
    }

    var windowText: String {
        guard let window else {
            return "none"
        }
        return "\(Int(window.frame.width))x\(Int(window.frame.height)) \(window.mode)"
    }
}
