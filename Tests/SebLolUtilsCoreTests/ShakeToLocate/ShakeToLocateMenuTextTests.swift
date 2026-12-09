import SebLolUtilsCore
import Testing

@Suite("Shake to Locate: menu text")
struct ShakeToLocateMenuTextTests {

    nonisolated private static let noGame = LeagueState(match: .notRunning, isClientOpen: false)
    nonisolated private static let lobby = LeagueState(match: .notRunning, isClientOpen: true)
    nonisolated private static let inMatch = LeagueState(match: .frontmost, isClientOpen: true)
    nonisolated private static let background = LeagueState(match: .background, isClientOpen: true)

    @Test("Descriptor: own toggle, off-subtitle, no permissions")
    func descriptor() {
        let descriptor = ShakeToLocateMenuText.descriptor

        #expect(descriptor.id == .shakeToLocate)
        #expect(descriptor.title == "Disable Shake to Locate")
        #expect(descriptor.offSubtitle == "Stops the cursor growing when shaken")
        #expect(descriptor.permissions.isEmpty)
    }

    nonisolated struct SubtitleRow: Sendable, CustomTestStringConvertible {

        let isEnabled: Bool
        let status: ShakeToLocateStatus
        let league: LeagueState
        let expected: String?

        var testDescription: String { "\(status) enabled=\(isEnabled) \(league.match)" }

        init(_ isEnabled: Bool, _ status: ShakeToLocateStatus, _ league: LeagueState, _ expected: String?) {
            self.isEnabled = isEnabled
            self.status = status
            self.league = league
            self.expected = expected
        }
    }

    nonisolated static let subtitleRows: [SubtitleRow] = [
        SubtitleRow(false, .idle, noGame, nil),
        SubtitleRow(true, .idle, noGame, nil),
        SubtitleRow(true, .idle, lobby, "Applies when the match starts"),
        SubtitleRow(true, .idle, inMatch, "Paused until the match ends"),
        SubtitleRow(true, .idle, background, "Paused while the game is in the background"),
        SubtitleRow(true, .active, inMatch, "Shake to locate off · restores when the match ends"),
        SubtitleRow(true, .alreadyOff, inMatch, "Already off in System Settings"),
        SubtitleRow(true, .unrecognizedSetting, inMatch, "Left alone · unusual value in preferences"),
        SubtitleRow(true, .applyFailed, inMatch, "Failed – your settings are unchanged"),
        SubtitleRow(true, .restorePending, noGame, "Restore pending"),
        SubtitleRow(false, .unavailable, noGame, "Not available on this version of macOS"),
    ]

    @Test("Subtitle per state", arguments: subtitleRows)
    func subtitle(row: SubtitleRow) {
        let presentation = ShakeToLocateMenuText.presentation(
            isEnabled: row.isEnabled,
            status: row.status,
            notice: nil,
            league: row.league,
        )

        #expect(presentation.subtitle == row.expected)
    }

    @Test(
        "Icon activity per status",
        arguments: [
            (ShakeToLocateStatus.idle, FeatureActivity.idle),
            (.active, .active),
            (.alreadyOff, .idle),
            (.unrecognizedSetting, .idle),
            (.applyFailed, .attention),
            (.restorePending, .attention),
            (.unavailable, .idle),
        ] as [(ShakeToLocateStatus, FeatureActivity)],
    )
    func activity(status: ShakeToLocateStatus, expected: FeatureActivity) {
        let presentation = ShakeToLocateMenuText.presentation(
            isEnabled: true,
            status: status,
            notice: nil,
            league: Self.inMatch,
        )

        #expect(presentation.activity == expected)
    }

    @Test("Active: Option shows a Restore Now alternate")
    func alternate() {
        let presentation = ShakeToLocateMenuText.presentation(
            isEnabled: true,
            status: .active,
            notice: nil,
            league: Self.inMatch,
        )

        #expect(presentation.alternate == MenuItemModel(
            .standard(
                title: "Turn Shake to Locate Back On Now",
                action: .feature(.shakeToLocate, .restoreNow),
                keyEquivalent: nil,
            ),
            isAlternate: true,
        ))
    }

    @Test("Failed apply: warning with Try Again plus a diagnostics alternate")
    func failedWarnings() {
        let presentation = ShakeToLocateMenuText.presentation(
            isEnabled: true,
            status: .applyFailed,
            notice: nil,
            league: Self.inMatch,
        )

        #expect(presentation.warnings.count == 2)
        #expect(presentation.warnings.last?.isAlternate == true)
    }
}
