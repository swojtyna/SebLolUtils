import SebLolUtilsCore
import Testing

@Suite("Raw mouse menu text")
struct RawMouseMenuTextTests {

    nonisolated struct SubtitleRow: Sendable, CustomTestStringConvertible {

        let name: String
        let enabled: Bool
        let status: RawMouseStatus
        let match: GameState
        let lobby: Bool
        let expected: String

        var testDescription: String { name }

        init(
            _ name: String,
            _ enabled: Bool,
            _ status: RawMouseStatus,
            _ match: GameState,
            _ lobby: Bool,
            _ expected: String,
        ) {
            self.name = name
            self.enabled = enabled
            self.status = status
            self.match = match
            self.lobby = lobby
            self.expected = expected
        }
    }

    nonisolated static let explainer = "Turns off acceleration during a match, restores it after"
    nonisolated static let holding = "Acceleration off · restores when the match ends"
    nonisolated static let background = "Paused while the game is in the background"
    nonisolated static let conflictStatus = RawMouseStatus.conflict(deviceName: "M", suspectedApps: [])

    nonisolated static let subtitleRows: [SubtitleRow] = [
        SubtitleRow("A off, no game", false, .off, .notRunning, false, explainer),
        SubtitleRow("B armed, no game", true, .waitingForGame, .notRunning, false, "Waiting for a match"),
        SubtitleRow("C armed, lobby", true, .waitingForGame, .notRunning, true, "Applies when the match starts"),
        SubtitleRow("D active", true, .active(deviceCount: 1), .frontmost, true, holding),
        SubtitleRow("D off in match", false, .off, .frontmost, true, "Off · your settings are untouched"),
        SubtitleRow("no mouse", true, .active(deviceCount: 0), .frontmost, false, "No mouse with acceleration found"),
        SubtitleRow("background", true, .waitingForGame, .background, true, background),
        SubtitleRow("frontmost, released", true, .waitingForGame, .frontmost, false, "Paused until the match ends"),
        SubtitleRow("F write failed", true, .writeFailed, .frontmost, false, "Failed – your settings are unchanged"),
        SubtitleRow("conflict", true, conflictStatus, .frontmost, false, "Paused – another app is changing the mouse"),
        SubtitleRow("restore pending", true, .restorePending, .notRunning, false, "Restore pending"),
    ]

    nonisolated static let activityRows: [(RawMouseStatus, FeatureActivity)] = [
        (.off, .idle),
        (.waitingForGame, .idle),
        (.active(deviceCount: 0), .idle),
        (.active(deviceCount: 2), .active),
        (.writeFailed, .attention),
        (.conflict(deviceName: "M", suspectedApps: []), .attention),
        (.restorePending, .attention),
    ]

    @Test("Subtitle follows the live state", arguments: subtitleRows)
    func subtitleTable(row: SubtitleRow) {
        let sut = presentation(
            row.status,
            enabled: row.enabled,
            league: LeagueState(match: row.match, isClientOpen: row.lobby),
        )

        #expect(sut.subtitle == row.expected)
    }

    @Test("Activity is active only while holding a device and attention on errors", arguments: activityRows)
    func activityTable(status: RawMouseStatus, expected: FeatureActivity) {
        #expect(presentation(status).activity == expected)
    }

    @Test("Restore Now is an Option alternate only while holding a device")
    func restoreNowAlternate() {
        #expect(presentation(.active(deviceCount: 1)).alternate == MenuItemModel(
            .standard(
                title: "Restore Pointer Settings Now",
                action: .feature(.rawMouse, .restoreNow),
                keyEquivalent: nil,
            ),
            isAlternate: true,
        ))
        #expect(presentation(.active(deviceCount: 0)).alternate == nil)
        #expect(presentation(.writeFailed).alternate == nil)
    }

    @Test("Notices name what launch recovery did")
    func notices() {
        let restored = presentation(.off, notice: .restoredAfterCrash).notice
        let corrupt = presentation(.off, notice: .corruptRecordMovedAside).notice

        #expect(restored == "✓ Restored pointer settings after SebLolUtils quit unexpectedly")
        #expect(corrupt == "Saved pointer settings were unreadable · "
            + "replug the mouse or move the Tracking speed slider")
        #expect(presentation(.off).notice == nil)
    }
}

// MARK: - Helpers

private extension RawMouseMenuTextTests {

    func presentation(
        _ status: RawMouseStatus,
        enabled: Bool = true,
        notice: RecoveryNotice? = nil,
        league: LeagueState = LeagueState(match: .notRunning, isClientOpen: false),
    ) -> FeaturePresentation {
        RawMouseMenuText.presentation(isEnabled: enabled, status: status, notice: notice, league: league)
    }
}
