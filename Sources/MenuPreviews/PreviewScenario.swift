import SebLolUtilsCore

/// One representative `AppState` with all six features rendered into `docs/images/<fileName>.png`.
struct PreviewScenario {

    let fileName: String
    let state: AppState
    /// Draws the Option alternates in place of the items they replace, as NSMenu does while Option is held.
    var isOptionHeld = false

    static let noGame = LeagueState(match: .notRunning, isClientOpen: false)
    static let lobby = LeagueState(match: .notRunning, isClientOpen: true)
    static let match = LeagueState(match: .frontmost, isClientOpen: true)

    /// v0.2 in a match: five features on and working, Restore League Cursor off.
    static let playing = PreviewFeatures(
        rawMouse: .active(deviceCount: 1),
        cursorLock: lockedArea.map(CursorLockStatus.locked) ?? .noWindow,
        hotCorners: .active(count: 2),
        shake: .active,
        shortcuts: .active(count: 12),
    )

    static let all: [Self] = [
        Self(fileName: "menu-no-game", state: state(noGame, PreviewFeatures())),
        Self(fileName: "menu-lobby", state: state(lobby, lobbyFeatures)),
        Self(fileName: "menu-in-match", state: state(match, playing, loginItem: .enabled)),
        Self(fileName: "menu-in-match-option", state: state(match, playing, loginItem: .enabled), isOptionHeld: true),
        Self(fileName: "menu-write-failed", state: state(match, with(rawMouse: .writeFailed), loginItem: .enabled)),
        Self(
            fileName: "menu-conflict",
            state: state(match, with(rawMouse: .conflict(deviceName: "Gaming Mouse", suspectedApps: []))),
        ),
        Self(fileName: "menu-restore-pending", state: state(lobby, restorePending, loginItem: .enabled)),
        Self(fileName: "menu-restored-after-crash", state: state(noGame, restoredAfterCrash)),
        Self(fileName: "menu-permission", state: state(noGame, needsInputMonitoring)),
    ]
}

// MARK: - Private

private extension PreviewScenario {

    static let lockedArea = LockAreaResolver.resolve(
        .gameWindow,
        window: DetectedWindow(frame: PreviewFeatures.display.bounds, mode: .displaySized),
        displays: [PreviewFeatures.display],
    )

    static let lobbyFeatures = PreviewFeatures(
        rawMouse: .waitingForGame,
        cursorLock: .waitingForGame,
        hotCorners: .active(count: 2),
        shake: .idle,
    )

    static let restorePending = PreviewFeatures(rawMouse: .restorePending, hotCorners: .active(count: 2))

    static let restoredAfterCrash = PreviewFeatures(rawMouse: .waitingForGame, rawMouseNotice: .restoredAfterCrash)

    static let needsInputMonitoring = PreviewFeatures(
        rawMouse: .waitingForGame,
        cursorLock: .needsPermission,
        cursorLockMissing: [.inputMonitoring],
    )

    static func with(rawMouse: RawMouseStatus) -> PreviewFeatures {
        var features = playing
        features.rawMouse = rawMouse
        return features
    }

    static func state(
        _ league: LeagueState,
        _ features: PreviewFeatures,
        loginItem: LoginItemStatus = .notRegistered,
    ) -> AppState {
        AppState(league: league, features: features.rows(league), loginItemStatus: loginItem)
    }
}
