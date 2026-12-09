/// Block System Shortcuts in the menu: subtitle, warnings, notice, the groups submenu and icon activity, as a pure
/// function of its status.
public enum SystemShortcutsMenuText {

    public static let descriptor = FeatureDescriptor(
        id: .systemShortcuts,
        title: "Block System Shortcuts",
        offSubtitle: Text.offSubtitle,
    )

    // MARK: - Public

    public static func presentation(
        isEnabled: Bool,
        status: SystemShortcutsStatus,
        notice: SystemSettingNotice?,
        blockedGroups: Set<ShortcutGroup>,
        league: LeagueState,
    ) -> FeaturePresentation {
        FeaturePresentation(
            subtitle: subtitle(isEnabled: isEnabled, status: status, blockedGroups: blockedGroups, league: league),
            warnings: warnings(status),
            notice: noticeText(notice),
            options: [groupsSubmenu(blockedGroups)],
            activity: activity(status),
        )
    }
}

// MARK: - Private

private extension SystemShortcutsMenuText {

    enum Text {

        static let offSubtitle = "Mission Control, Spotlight and more"
        static let submenu = "Shortcuts to Block"
        static let restoredAfterCrash = "✓ Restored system shortcuts after SebLolUtils quit unexpectedly"
        static let corruptRecord = "Saved shortcut settings were unreadable · log out and back in to reset them"
        static let applyFailed = "⚠︎ Couldn't block some system shortcuts · Try Again"
        static let restorePending = "⚠︎ System shortcuts not restored · Restore Now"
        static let conflict = "⚠︎ Another app keeps turning shortcuts back on · Try Again"
    }

    static func groupsSubmenu(_ blocked: Set<ShortcutGroup>) -> MenuItemModel {
        let toggles = ShortcutGroup.allCases.map { group in
            MenuItemModel(.toggle(
                title: group.title,
                subtitle: nil,
                isOn: blocked.contains(group),
                isEnabled: true,
                action: .feature(.systemShortcuts, .toggleOption(group.rawValue)),
            ))
        }
        return MenuItemModel(.submenu(title: Text.submenu, items: toggles))
    }

    static func noticeText(_ notice: SystemSettingNotice?) -> String? {
        switch notice {
        case .restoredAfterCrash, .restoredAtNextLogin:
            Text.restoredAfterCrash
        case .corruptRecordMovedAside, .staleRecordDropped:
            Text.corruptRecord
        case nil:
            nil
        }
    }

    static func warnings(_ status: SystemShortcutsStatus) -> [MenuItemModel] {
        switch status {
        case .applyFailed:
            [MenuItemModel(.warning(title: Text.applyFailed, action: .feature(.systemShortcuts, .retry)))]
        case .restorePending:
            [MenuItemModel(.warning(title: Text.restorePending, action: .feature(.systemShortcuts, .restoreNow)))]
        case .conflict:
            [MenuItemModel(.warning(title: Text.conflict, action: .feature(.systemShortcuts, .retry)))]
        case .idle, .active:
            []
        }
    }

    static func activity(_ status: SystemShortcutsStatus) -> FeatureActivity {
        switch status {
        case .applyFailed, .restorePending, .conflict:
            .attention
        case .active:
            .active
        case .idle:
            .idle
        }
    }

    static func subtitle(
        isEnabled: Bool,
        status: SystemShortcutsStatus,
        blockedGroups: Set<ShortcutGroup>,
        league: LeagueState,
    ) -> String? {
        switch status {
        case .restorePending:
            return "Restore pending"
        case .applyFailed:
            return "Failed – some shortcuts still work"
        case .conflict(let count):
            return "\(count) turned back on by another app"
        case .active:
            return "Shortcuts blocked · restored when the match ends"
        case .idle:
            break
        }
        guard isEnabled else {
            return nil
        }
        return blockedGroups.isEmpty ? "No shortcut group selected" : waitingSubtitle(league)
    }

    static func waitingSubtitle(_ league: LeagueState) -> String? {
        switch league.match {
        case .frontmost:
            "Nothing to block · shortcuts already off"
        case .background:
            "Paused while the game is in the background"
        case .notRunning:
            league.isClientOpen ? "Applies when the match starts" : nil
        }
    }
}
