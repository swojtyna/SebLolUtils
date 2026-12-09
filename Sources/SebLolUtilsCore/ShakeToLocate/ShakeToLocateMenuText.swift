/// Disable Shake to Locate in the menu: subtitle, warnings, notice, Option alternate and icon activity, as a pure
/// function of its status (menu-ux.md §3 conventions, same wording style as Raw Mouse).
public enum ShakeToLocateMenuText {

    public static let descriptor = FeatureDescriptor(
        id: .shakeToLocate,
        title: "Disable Shake to Locate",
        offSubtitle: "Stops the cursor growing when shaken",
    )

    // MARK: - Public

    public static func presentation(
        isEnabled: Bool,
        status: ShakeToLocateStatus,
        notice: SystemSettingNotice?,
        league: LeagueState,
    ) -> FeaturePresentation {
        FeaturePresentation(
            subtitle: subtitle(isEnabled: isEnabled, status: status, league: league),
            warnings: warnings(status),
            notice: noticeText(notice),
            alternate: alternate(status),
            activity: activity(status),
        )
    }
}

// MARK: - Private

private extension ShakeToLocateMenuText {

    enum Text {

        static let unavailable = "Not available on this version of macOS"
        static let restoredAfterCrash = "✓ Restored Shake to Locate after SebLolUtils quit unexpectedly"
        static let restoredAtNextLogin = "✓ Turned Shake to Locate back on · takes effect after you log out"
        static let corruptRecord = "Saved Shake to Locate setting was unreadable · "
            + "check System Settings → Accessibility → Display"
        static let staleRecord = "Shake to Locate was left off over a week ago · not changed, check System Settings"
        static let applyFailed = "⚠︎ Couldn't turn off Shake to Locate · Try Again"
        static let restorePending = "⚠︎ Shake to Locate not restored · Restore Now"
        static let restoreNow = "Turn Shake to Locate Back On Now"
        static let copyDiagnostics = "Copy Diagnostic Info"
        static let noJournal = "⚠︎ Can't save restore data (Application Support) · Copy Diagnostic Info"
    }

    static func noticeText(_ notice: SystemSettingNotice?) -> String? {
        switch notice {
        case .restoredAfterCrash:
            Text.restoredAfterCrash
        case .restoredAtNextLogin:
            Text.restoredAtNextLogin
        case .corruptRecordMovedAside:
            Text.corruptRecord
        case .staleRecordDropped:
            Text.staleRecord
        case nil:
            nil
        }
    }

    static func warnings(_ status: ShakeToLocateStatus) -> [MenuItemModel] {
        switch status {
        case .applyFailed:
            let diagnostics = MenuItemModel(
                .standard(title: Text.copyDiagnostics, action: .copyDiagnostics, keyEquivalent: nil),
                isAlternate: true,
            )
            let retry = MenuAction.feature(.shakeToLocate, .retry)
            return [MenuItemModel(.warning(title: Text.applyFailed, action: retry)), diagnostics]
        case .restorePending:
            let restore = MenuAction.feature(.shakeToLocate, .restoreNow)
            return [MenuItemModel(.warning(title: Text.restorePending, action: restore))]
        case .noJournal:
            return [MenuItemModel(.warning(title: Text.noJournal, action: .copyDiagnostics))]
        case .unavailable, .idle, .active, .alreadyOff, .unrecognizedSetting:
            return []
        }
    }

    static func alternate(_ status: ShakeToLocateStatus) -> MenuItemModel? {
        guard status == .active else {
            return nil
        }
        return MenuItemModel(
            .standard(title: Text.restoreNow, action: .feature(.shakeToLocate, .restoreNow), keyEquivalent: nil),
            isAlternate: true,
        )
    }

    static func activity(_ status: ShakeToLocateStatus) -> FeatureActivity {
        switch status {
        case .active:
            .active
        case .applyFailed, .restorePending, .noJournal:
            .attention
        case .unavailable, .idle, .alreadyOff, .unrecognizedSetting:
            .idle
        }
    }

    static func subtitle(isEnabled: Bool, status: ShakeToLocateStatus, league: LeagueState) -> String? {
        if status == .unavailable {
            return Text.unavailable
        }
        guard isEnabled else {
            return nil
        }
        return fixedSubtitle(status) ?? waitingSubtitle(league)
    }

    /// nil while idle: the subtitle then follows the game.
    static func fixedSubtitle(_ status: ShakeToLocateStatus) -> String? {
        switch status {
        case .active:
            "Shake to locate off · restores when the match ends"
        case .alreadyOff:
            "Already off in System Settings"
        case .unrecognizedSetting:
            "Left alone · unusual value in preferences"
        case .applyFailed:
            "Failed – your settings are unchanged"
        case .restorePending:
            "Restore pending"
        case .noJournal:
            "Off · nowhere to save your setting for restore"
        case .idle, .unavailable:
            nil
        }
    }

    static func waitingSubtitle(_ league: LeagueState) -> String? {
        switch league.match {
        case .frontmost:
            "Paused until the match ends"
        case .background:
            "Paused while the game is in the background"
        case .notRunning:
            league.isClientOpen ? "Applies when the match starts" : nil
        }
    }
}
