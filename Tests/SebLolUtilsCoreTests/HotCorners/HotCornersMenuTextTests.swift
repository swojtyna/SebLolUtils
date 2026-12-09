import SebLolUtilsCore
import Testing

@Suite("Hot corners menu text")
struct HotCornersMenuTextTests {

    nonisolated struct SubtitleRow: Sendable, CustomTestStringConvertible {

        let enabled: Bool
        let status: HotCornersStatus
        let match: GameState
        let expected: String

        var testDescription: String { expected }

        init(_ enabled: Bool, _ status: HotCornersStatus, _ match: GameState, _ expected: String) {
            self.enabled = enabled
            self.status = status
            self.match = match
            self.expected = expected
        }
    }

    nonisolated static let subtitleRows: [SubtitleRow] = [
        SubtitleRow(false, .off, .notRunning, "Off while League is running · Dock restarts once"),
        SubtitleRow(false, .off, .frontmost, "Off · your Hot Corners are untouched"),
        SubtitleRow(true, .waitingForGame, .notRunning, "Turns them off when League opens"),
        SubtitleRow(true, .active(count: 2), .background, "Hot Corners off · back when League quits"),
        SubtitleRow(true, .active(count: 0), .frontmost, "No Hot Corners set"),
        SubtitleRow(true, .paused, .frontmost, "Restored · off again next time League starts"),
        SubtitleRow(true, .managed, .frontmost, "Managed by your organization · not changed"),
        SubtitleRow(true, .applyFailed, .frontmost, "Failed – your Hot Corners are unchanged"),
        SubtitleRow(true, .restorePending, .notRunning, "Restore pending"),
        SubtitleRow(true, .applyDeferred, .frontmost, "Turns them off after this match"),
        SubtitleRow(false, .restoreDeferred(count: 1), .frontmost, "Restores them after this match"),
    ]

    @Test("Subtitle per state", arguments: subtitleRows)
    func subtitle(_ row: SubtitleRow) {
        let presentation = present(row.status, enabled: row.enabled, match: row.match)

        #expect(presentation.subtitle == row.expected)
    }

    @Test("Descriptor: own checkbox, off-by-default explainer, no permissions")
    func descriptor() {
        let descriptor = HotCornersMenuText.descriptor

        #expect(descriptor.id == .hotCorners)
        #expect(descriptor.title == "Disable Hot Corners")
        #expect(descriptor.permissions.isEmpty)
    }

    @Test("Failures are worded as the fix and badge the icon")
    func warnings() {
        let failed = present(.applyFailed)
        let pending = present(.restorePending)

        #expect(failed.warnings.map(\.kind) == [
            .warning(title: "⚠︎ Couldn't turn off Hot Corners · Try Again", action: .feature(.hotCorners, .retry)),
        ])
        #expect(pending.warnings.map(\.kind) == [
            .warning(title: "⚠︎ Hot Corners not restored · Restore Now", action: .feature(.hotCorners, .restoreNow)),
        ])
        #expect(failed.activity == .attention)
        #expect(pending.activity == .attention)
    }

    @Test("Active with corners: filled icon and an Option-only Restore Now")
    func active() {
        let active = present(.active(count: 1))
        let nothing = present(.active(count: 0))

        #expect(active.activity == .active)
        #expect(active.alternate?.isAlternate == true)
        #expect(nothing.activity == .idle)
        #expect(nothing.alternate == nil)
    }

    @Test("Notices")
    func notices() {
        let restored = HotCornersMenuText.presentation(
            isEnabled: false,
            status: .off,
            notice: .restoredAfterCrash,
            league: LeagueState(match: .notRunning, isClientOpen: false),
        )

        #expect(restored.notice == "✓ Restored Hot Corners after SebLolUtils quit unexpectedly")
    }

    // MARK: - Helpers

    private func present(
        _ status: HotCornersStatus,
        enabled: Bool = true,
        match: GameState = .frontmost,
    ) -> FeaturePresentation {
        HotCornersMenuText.presentation(
            isEnabled: enabled,
            status: status,
            notice: nil,
            league: LeagueState(match: match, isClientOpen: true),
        )
    }
}
