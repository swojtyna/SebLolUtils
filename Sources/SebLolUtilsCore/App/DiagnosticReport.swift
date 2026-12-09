/// The text "Copy Diagnostic Info" puts on the pasteboard for bug reports.
/// No personal data: device product names are left out (Bluetooth devices can carry the owner's name), only
/// display-only vendor/product IDs and values; no paths, serials or registry IDs.
public struct DiagnosticReport: Equatable, Sendable {

    public let info: AppInfo
    public let state: AppState
    public let policy: ActivationPolicy
    public let systemAcceleration: Int32?
    public let devices: [DeviceReading]

    public init(
        info: AppInfo,
        state: AppState,
        policy: ActivationPolicy,
        systemAcceleration: Int32?,
        devices: [DeviceReading],
    ) {
        self.info = info
        self.state = state
        self.policy = policy
        self.systemAcceleration = systemAcceleration
        self.devices = devices
    }

    // MARK: - Public

    public var text: String {
        (headerLines + stateLines + deviceLines).joined(separator: "\n") + "\n"
    }
}

// MARK: - Private

private extension DiagnosticReport {

    var headerLines: [String] {
        [
            "SebLolUtils \(info.version) (\(info.build))",
            "macOS: \(info.osVersion), \(info.architecture)",
        ]
    }

    var stateLines: [String] {
        [
            "Raw Mouse: \(state.isRawMouseEnabled ? "on" : "off"), status \(describe(state.rawMouseStatus))",
            "Policy: \(policy.rawValue)",
            "League: match \(describe(state.league.match)), client \(state.league.isClientOpen ? "open" : "closed")",
            "Launch at Login: \(describe(state.loginItemStatus))\(state.loginItemFailed ? ", last change failed" : "")",
            "Recovery notice: \(describe(state.recoveryNotice))",
            "System acceleration: \(describe(systemAcceleration))",
        ]
    }

    var deviceLines: [String] {
        let lines = devices.enumerated().map { index, reading in
            let device = reading.device
            return "  \(index + 1). vendor \(hex(device.vendorID)) product \(hex(device.productID)) "
                + "\(device.accelerationKey) = \(describe(reading.acceleration))"
        }
        return ["Mice: \(devices.count)"] + lines
    }

    func describe(_ status: RawMouseStatus) -> String {
        switch status {
        case .off:
            "off"
        case .waitingForGame:
            "waiting for game"
        case .active(let count):
            "active on \(count) device(s)"
        case .conflict(_, let apps):
            "conflict, suspected: \(apps.isEmpty ? "unknown" : apps.joined(separator: ", "))"
        case .writeFailed:
            "write failed"
        case .restorePending:
            "restore pending"
        }
    }

    func describe(_ match: GameState) -> String {
        switch match {
        case .notRunning:
            "not running"
        case .background:
            "background"
        case .frontmost:
            "frontmost"
        }
    }

    func describe(_ status: LoginItemStatus) -> String {
        switch status {
        case .notRegistered:
            "not registered"
        case .enabled:
            "enabled"
        case .requiresApproval:
            "requires approval"
        case .notFound:
            "not found"
        }
    }

    func describe(_ notice: RecoveryNotice?) -> String {
        switch notice {
        case .restoredAfterCrash:
            "restored after crash"
        case .corruptRecordMovedAside:
            "corrupt record moved aside"
        case nil:
            "none"
        }
    }

    func describe(_ value: Int32?) -> String {
        value.map(String.init) ?? "unreadable"
    }

    func hex(_ value: Int?) -> String {
        guard let value else {
            return "?"
        }
        let digits = String(value, radix: 16, uppercase: true)
        return "0x" + String(repeating: "0", count: max(0, 4 - digits.count)) + digits
    }
}
