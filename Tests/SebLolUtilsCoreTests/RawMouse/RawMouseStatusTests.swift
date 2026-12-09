import SebLolUtilsCore
import Testing

@Suite("Raw mouse status derivation")
struct RawMouseStatusTests {

    nonisolated struct Row: Sendable, CustomTestStringConvertible {

        let name: String
        let isEnabled: Bool
        let isDesired: Bool
        let heldCount: Int
        let holdFailed: Bool
        let conflictDevice: String?
        let expected: RawMouseStatus

        var testDescription: String { name }

        init(
            _ name: String,
            _ flags: (isEnabled: Bool, isDesired: Bool, holdFailed: Bool),
            _ heldCount: Int,
            _ conflictDevice: String?,
            _ expected: RawMouseStatus,
        ) {
            self.name = name
            isEnabled = flags.isEnabled
            isDesired = flags.isDesired
            holdFailed = flags.holdFailed
            self.heldCount = heldCount
            self.conflictDevice = conflictDevice
            self.expected = expected
        }
    }

    nonisolated static let rows: [Row] = [
        Row("held while not desired", (false, false, false), 1, nil, .restorePending),
        Row("off", (false, false, false), 0, nil, .off),
        Row("waiting", (true, false, false), 0, nil, .waitingForGame),
        Row("write failed beats conflict", (true, true, true), 1, "M", .writeFailed),
        Row("conflict", (true, true, false), 1, "M", .conflict(deviceName: "M", suspectedApps: ["X"])),
        Row("active", (true, true, false), 2, nil, .active(deviceCount: 2)),
    ]

    @Test("Status follows pending > off > waiting > failed > conflict > active", arguments: rows)
    func status(row: Row) {
        let sut = RawMouseStatus(
            isEnabled: row.isEnabled,
            isDesired: row.isDesired,
            heldCount: row.heldCount,
            holdFailed: row.holdFailed,
            conflict: row.conflictDevice.map { (deviceName: $0, suspectedApps: ["X"]) },
        )

        #expect(sut == row.expected)
    }
}
