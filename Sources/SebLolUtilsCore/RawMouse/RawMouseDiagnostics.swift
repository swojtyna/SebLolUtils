/// Raw Mouse lines for Copy Diagnostic Info. No personal data: device product names are left out (Bluetooth devices
/// can carry the owner's name), only display-only vendor/product IDs and values; no paths, serials or registry IDs.
public struct RawMouseDiagnostics: Equatable, Sendable {

    public let isEnabled: Bool
    public let status: RawMouseStatus
    public let notice: RecoveryNotice?
    public let systemAcceleration: Int32?
    public let devices: [DeviceReading]

    public init(
        isEnabled: Bool,
        status: RawMouseStatus,
        notice: RecoveryNotice?,
        systemAcceleration: Int32?,
        devices: [DeviceReading],
    ) {
        self.isEnabled = isEnabled
        self.status = status
        self.notice = notice
        self.systemAcceleration = systemAcceleration
        self.devices = devices
    }

    // MARK: - Public

    public var lines: [String] {
        [
            "Raw Mouse: \(isEnabled ? "on" : "off"), status \(describe(status))",
            "Recovery notice: \(describe(notice))",
            "System acceleration: \(describe(systemAcceleration))",
        ] + deviceLines
    }
}

// MARK: - Private

private extension RawMouseDiagnostics {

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
