import SebLolUtilsCore
import Testing

@Suite("Block System Shortcuts: menu text")
struct SystemShortcutsMenuTextTests {

    private let noGame = LeagueState(match: .notRunning, isClientOpen: false)

    @Test("Groups submenu: one checkbox per group in order, each toggling its own option")
    func submenu() {
        let presentation = makePresentation(blockedGroups: [.spaces])

        guard case let .submenu(title, items) = presentation.options.first?.kind else {
            Issue.record("no submenu")
            return
        }
        #expect(title == "Shortcuts to Block")
        #expect(items.map(\.kind) == ShortcutGroup.allCases.map { group in
            .toggle(
                title: group.title,
                subtitle: nil,
                isOn: group == .spaces,
                isEnabled: true,
                action: .feature(.systemShortcuts, .toggleOption(group.rawValue)),
            )
        })
    }

    @Test(
        "Status maps to subtitle and icon activity",
        arguments: [
            (SystemShortcutsStatus.idle, nil, FeatureActivity.idle),
            (.active(count: 3), "Shortcuts blocked · restored when the match ends", .active),
            (.applyFailed(count: 1), "Failed – some shortcuts still work", .attention),
            (.restorePending, "Restore pending", .attention),
            (.conflict(count: 2), "2 turned back on by another app", .attention),
        ] as [(SystemShortcutsStatus, String?, FeatureActivity)],
    )
    func statusMapping(status: SystemShortcutsStatus, subtitle: String?, activity: FeatureActivity) {
        let presentation = makePresentation(status: status)

        #expect(presentation.subtitle == subtitle)
        #expect(presentation.activity == activity)
        #expect(presentation.warnings.isEmpty == (activity != .attention))
    }

    @Test("Enabled with every group unchecked says so")
    func noGroups() {
        #expect(makePresentation(blockedGroups: []).subtitle == "No shortcut group selected")
    }

    @Test("Off with no game: no own subtitle, so the menu shows the explainer")
    func offExplainer() {
        let presentation = SystemShortcutsMenuText.presentation(
            isEnabled: false,
            status: .idle,
            notice: nil,
            blockedGroups: Set(ShortcutGroup.allCases),
            league: noGame,
        )

        #expect(presentation.subtitle == nil)
        #expect(SystemShortcutsMenuText.descriptor.offSubtitle == "Mission Control, Spotlight and more")
    }
}

// MARK: - Helpers

private extension SystemShortcutsMenuTextTests {

    func makePresentation(
        status: SystemShortcutsStatus = .idle,
        blockedGroups: Set<ShortcutGroup> = Set(ShortcutGroup.allCases),
    ) -> FeaturePresentation {
        SystemShortcutsMenuText.presentation(
            isEnabled: true,
            status: status,
            notice: nil,
            blockedGroups: blockedGroups,
            league: noGame,
        )
    }
}
