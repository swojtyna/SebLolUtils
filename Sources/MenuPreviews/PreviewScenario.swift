import SebLolUtilsCore

/// One representative `AppState` rendered into `docs/images/<fileName>.png`.
struct PreviewScenario {

    let fileName: String
    let state: AppState
    /// Draws the Option alternates in place of the items they replace, as NSMenu does while Option is held.
    var isOptionHeld = false

    static let lobby = LeagueState(match: .notRunning, isClientOpen: true)

    static let all: [Self] = [
        Self(fileName: "menu-no-game", state: rawMouse(enabled: false, .off)),
        Self(fileName: "menu-lobby", state: rawMouse(.waitingForGame, league: lobby)),
        Self(fileName: "menu-in-match", state: inMatch(.active(deviceCount: 1))),
        Self(fileName: "menu-in-match-option", state: inMatch(.active(deviceCount: 1)), isOptionHeld: true),
        Self(fileName: "menu-write-failed", state: inMatch(.writeFailed)),
        Self(
            fileName: "menu-conflict",
            state: inMatch(.conflict(deviceName: "Gaming Mouse", suspectedApps: [])),
        ),
        Self(fileName: "menu-restore-pending", state: rawMouse(.restorePending, league: lobby, loginItem: .enabled)),
        Self(fileName: "menu-restored-after-crash", state: rawMouse(.waitingForGame, notice: .restoredAfterCrash)),
    ]

    private static func inMatch(_ status: RawMouseStatus) -> AppState {
        rawMouse(status, league: LeagueState(match: .frontmost, isClientOpen: true), loginItem: .enabled)
    }

    /// The menu with Raw Mouse as the only registered feature, as `FeatureHost` would report it.
    private static func rawMouse(
        enabled: Bool = true,
        _ status: RawMouseStatus,
        notice: RecoveryNotice? = nil,
        league: LeagueState = LeagueState(match: .notRunning, isClientOpen: false),
        loginItem: LoginItemStatus = .notRegistered,
    ) -> AppState {
        let presentation = RawMouseMenuText.presentation(
            isEnabled: enabled,
            status: status,
            notice: notice,
            league: league,
        )
        return AppState(
            league: league,
            features: [
                FeatureRowState(
                    descriptor: RawMouseMenuText.descriptor,
                    isEnabled: enabled,
                    presentation: presentation,
                ),
            ],
            loginItemStatus: loginItem,
        )
    }
}
