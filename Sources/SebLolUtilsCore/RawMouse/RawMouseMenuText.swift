/// Raw Mouse in the menu: subtitle, warnings, notice, Option alternate and icon activity, as a pure function of its
/// status (menu-ux.md §3). Texts moved verbatim from v0.1's `MenuModel`.
public enum RawMouseMenuText {

    public static let descriptor = FeatureDescriptor(
        id: .rawMouse,
        title: "Raw Mouse in Game",
        offSubtitle: Text.offSubtitle,
    )

    // MARK: - Public

    public static func presentation(
        isEnabled: Bool,
        status: RawMouseStatus,
        notice: RecoveryNotice?,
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

private extension RawMouseMenuText {

    enum Text {

        static let offSubtitle = "Turns off acceleration during a match, restores it after"
        static let restoredAfterCrash = "✓ Restored pointer settings after SebLolUtils quit unexpectedly"
        static let corruptRecord = "Saved pointer settings were unreadable · "
            + "replug the mouse or move the Tracking speed slider"
        static let writeFailed = "⚠︎ Raw Mouse couldn't turn off acceleration · Try Again"
        static let restorePending = "⚠︎ Pointer settings not restored · Restore Now"
        static let restoreNow = "Restore Pointer Settings Now"
        static let copyDiagnostics = "Copy Diagnostic Info"
    }

    static func noticeText(_ notice: RecoveryNotice?) -> String? {
        switch notice {
        case .restoredAfterCrash:
            Text.restoredAfterCrash
        case .corruptRecordMovedAside:
            Text.corruptRecord
        case nil:
            nil
        }
    }

    static func warnings(_ status: RawMouseStatus) -> [MenuItemModel] {
        let diagnostics = MenuItemModel(
            .standard(title: Text.copyDiagnostics, action: .copyDiagnostics, keyEquivalent: nil),
            isAlternate: true,
        )
        let retry = MenuAction.feature(.rawMouse, .retry)
        switch status {
        case .writeFailed:
            return [MenuItemModel(.warning(title: Text.writeFailed, action: retry)), diagnostics]
        case let .conflict(deviceName, suspectedApps):
            let writer = suspectedApps.isEmpty ? "Another app" : suspectedApps.joined(separator: ", ")
            let title = "⚠︎ \(writer) keeps changing \(deviceName) · Try Again"
            return [MenuItemModel(.warning(title: title, action: retry)), diagnostics]
        case .restorePending:
            let restore = MenuAction.feature(.rawMouse, .restoreNow)
            return [MenuItemModel(.warning(title: Text.restorePending, action: restore))]
        case .off, .waitingForGame, .active:
            return []
        }
    }

    static func alternate(_ status: RawMouseStatus) -> MenuItemModel? {
        guard case .active(let count) = status, count > 0 else {
            return nil
        }
        return MenuItemModel(
            .standard(title: Text.restoreNow, action: .feature(.rawMouse, .restoreNow), keyEquivalent: nil),
            isAlternate: true,
        )
    }

    static func activity(_ status: RawMouseStatus) -> FeatureActivity {
        switch status {
        case .writeFailed, .conflict, .restorePending:
            .attention
        case .active(let count) where count > 0:
            .active
        case .off, .waitingForGame, .active:
            .idle
        }
    }

    static func subtitle(isEnabled: Bool, status: RawMouseStatus, league: LeagueState) -> String {
        guard isEnabled else {
            return league.match == .notRunning ? Text.offSubtitle : "Off · your settings are untouched"
        }
        switch status {
        case .active(let count):
            return count > 0 ? "Acceleration off · restores when the match ends" : "No mouse with acceleration found"
        case .writeFailed:
            return "Failed – your settings are unchanged"
        case .conflict:
            return "Paused – another app is changing the mouse"
        case .restorePending:
            return "Restore pending"
        case .off, .waitingForGame:
            return waitingSubtitle(league)
        }
    }

    static func waitingSubtitle(_ league: LeagueState) -> String {
        switch league.match {
        case .frontmost:
            "Paused until the match ends"
        case .background:
            "Paused while the game is in the background"
        case .notRunning:
            league.isClientOpen ? "Applies when the match starts" : "Waiting for a match"
        }
    }
}
