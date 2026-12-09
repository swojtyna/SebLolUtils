import SebLolUtilsCore

/// One representative `AppState` rendered into `docs/images/<fileName>.png`.
struct PreviewScenario {

    let fileName: String
    let state: AppState
    /// Draws the Option alternates in place of the items they replace, as NSMenu does while Option is held.
    var isOptionHeld = false

    static let all: [Self] = [
        Self(fileName: "menu-no-game", state: AppState()),
        Self(
            fileName: "menu-lobby",
            state: AppState(
                league: LeagueState(match: .notRunning, isClientOpen: true),
                isRawMouseEnabled: true,
                rawMouseStatus: .waitingForGame,
            ),
        ),
        Self(fileName: "menu-in-match", state: inMatch(.active(deviceCount: 1))),
        Self(fileName: "menu-in-match-option", state: inMatch(.active(deviceCount: 1)), isOptionHeld: true),
        Self(fileName: "menu-write-failed", state: inMatch(.writeFailed)),
        Self(
            fileName: "menu-conflict",
            state: inMatch(.conflict(deviceName: "Gaming Mouse", suspectedApps: [])),
        ),
        Self(
            fileName: "menu-restore-pending",
            state: AppState(
                league: LeagueState(match: .notRunning, isClientOpen: true),
                isRawMouseEnabled: true,
                rawMouseStatus: .restorePending,
                loginItemStatus: .enabled,
            ),
        ),
        Self(
            fileName: "menu-restored-after-crash",
            state: AppState(
                isRawMouseEnabled: true,
                rawMouseStatus: .waitingForGame,
                recoveryNotice: .restoredAfterCrash,
            ),
        ),
    ]

    private static func inMatch(_ status: RawMouseStatus) -> AppState {
        AppState(
            league: LeagueState(match: .frontmost, isClientOpen: true),
            isRawMouseEnabled: true,
            rawMouseStatus: status,
            loginItemStatus: .enabled,
        )
    }
}
