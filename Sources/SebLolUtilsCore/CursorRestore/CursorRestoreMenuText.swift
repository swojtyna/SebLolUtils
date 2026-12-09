/// Restore League Cursor in the menu: subtitle, risk note, warning and activity, as a pure function of its status.
public enum CursorRestoreMenuText {

    public static let descriptor = FeatureDescriptor(
        id: .cursorRestore,
        title: "Restore League Cursor",
        offSubtitle: nil,
        permissions: [.accessibility],
    )

    // MARK: - Public

    public static func presentation(
        isEnabled: Bool,
        status: CursorRestoreStatus,
        league: LeagueState,
    ) -> FeaturePresentation {
        FeaturePresentation(
            subtitle: subtitle(isEnabled: isEnabled, status: status, league: league),
            warnings: warnings(status),
            options: isEnabled ? [] : riskNote,
            activity: status == .stopped ? .attention : .idle,
        )
    }
}

// MARK: - Private

private extension CursorRestoreMenuText {

    enum Text {

        static let explainer = "Presses A in the game when its cursor turns into the Mac arrow"
        static let riskInput = "Sends a fake key press to the game; Riot's anti-cheat stance is unknown"
        static let riskSideEffects = "Your next left click becomes attack-move; may type \"a\" in chat"
        static let watching = "Watching the cursor · presses A when it turns into the arrow"
        static let stopped = "Stopped · pressing A didn't bring the League cursor back"
        static let stoppedWarning = "⚠︎ Cursor Restore stopped after 3 tries · Try Again"
        static let background = "Paused while the game is in the background"
        static let lobby = "Works when the match starts"
    }

    static var riskNote: [MenuItemModel] {
        [MenuItemModel(.info(title: Text.riskInput)), MenuItemModel(.info(title: Text.riskSideEffects))]
    }

    static func warnings(_ status: CursorRestoreStatus) -> [MenuItemModel] {
        guard status == .stopped else {
            return []
        }
        return [MenuItemModel(.warning(title: Text.stoppedWarning, action: .feature(.cursorRestore, .retry)))]
    }

    static func subtitle(isEnabled: Bool, status: CursorRestoreStatus, league: LeagueState) -> String? {
        guard isEnabled else {
            return Text.explainer
        }
        switch status {
        case .watching:
            return Text.watching
        case .stopped:
            return Text.stopped
        case .idle:
            return waitingSubtitle(league)
        }
    }

    static func waitingSubtitle(_ league: LeagueState) -> String? {
        switch league.match {
        case .frontmost:
            nil // Waiting for permission: the menu model words that.
        case .background:
            Text.background
        case .notRunning:
            league.isClientOpen ? Text.lobby : nil
        }
    }
}
