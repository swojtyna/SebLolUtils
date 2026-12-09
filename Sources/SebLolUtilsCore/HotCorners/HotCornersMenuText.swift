/// Hot Corners in the menu: subtitle, warnings, notice, Option alternate and icon activity, as a pure function of its
/// status.
public enum HotCornersMenuText {

    public static let descriptor = FeatureDescriptor(
        id: .hotCorners,
        title: "Disable Hot Corners",
        offSubtitle: Text.offSubtitle,
    )

    // MARK: - Public

    public static func presentation(
        isEnabled: Bool,
        status: HotCornersStatus,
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

private extension HotCornersMenuText {

    enum Text {

        static let offSubtitle = "Off while League is running · Dock restarts once"
        static let restoredAfterCrash = "✓ Restored Hot Corners after SebLolUtils quit unexpectedly"
        static let corruptRecord = "Saved Hot Corners were unreadable · "
            + "check System Settings → Desktop & Dock → Hot Corners"
        static let applyFailed = "⚠︎ Couldn't turn off Hot Corners · Try Again"
        static let restorePending = "⚠︎ Hot Corners not restored · Restore Now"
        static let restoreNow = "Restore Hot Corners Now"
        static let noJournal = "⚠︎ Can't save restore data (Application Support) · Copy Diagnostic Info"
    }

    static func subtitle(isEnabled: Bool, status: HotCornersStatus, league: LeagueState) -> String {
        if case .restoreDeferred = status {
            return subtitle(status)
        }
        guard isEnabled else {
            return league.match == .notRunning ? Text.offSubtitle : "Off · your Hot Corners are untouched"
        }
        return subtitle(status)
    }

    static func subtitle(_ status: HotCornersStatus) -> String {
        switch status {
        case .active(let count):
            count > 0 ? "Hot Corners off · back when League quits" : "No Hot Corners set"
        case .applyDeferred:
            "Turns them off after this match"
        case .restoreDeferred:
            "Restores them after this match"
        case .paused:
            "Restored · off again next time League starts"
        case .managed:
            "Managed by your organization · not changed"
        case .noJournal:
            "Off · nowhere to save your settings for restore"
        case .applyFailed:
            "Failed – your Hot Corners are unchanged"
        case .restorePending:
            "Restore pending"
        case .off, .waitingForGame:
            "Turns them off when League opens"
        }
    }

    static func warnings(_ status: HotCornersStatus) -> [MenuItemModel] {
        switch status {
        case .applyFailed:
            [MenuItemModel(.warning(title: Text.applyFailed, action: .feature(.hotCorners, .retry)))]
        case .restorePending:
            [MenuItemModel(.warning(title: Text.restorePending, action: .feature(.hotCorners, .restoreNow)))]
        case .noJournal:
            [MenuItemModel(.warning(title: Text.noJournal, action: .copyDiagnostics))]
        case .off, .waitingForGame, .applyDeferred, .paused, .active, .restoreDeferred, .managed:
            []
        }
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

    static func alternate(_ status: HotCornersStatus) -> MenuItemModel? {
        guard case .active(let count) = status, count > 0 else {
            return nil
        }
        return MenuItemModel(
            .standard(title: Text.restoreNow, action: .feature(.hotCorners, .restoreNow), keyEquivalent: nil),
            isAlternate: true,
        )
    }

    static func activity(_ status: HotCornersStatus) -> FeatureActivity {
        switch status {
        case .applyFailed, .restorePending, .noJournal:
            .attention
        case .active(let count) where count > 0:
            .active
        case .restoreDeferred:
            .active
        case .off, .waitingForGame, .applyDeferred, .paused, .active, .managed:
            .idle
        }
    }
}
