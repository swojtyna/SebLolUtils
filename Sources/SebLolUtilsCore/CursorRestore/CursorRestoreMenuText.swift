/// Restore League Cursor in the menu: subtitle, warning and activity, as a pure function of its status. The risk note
/// is the enable alert, shown once before the first turn-on (R2 UX).
public enum CursorRestoreMenuText {

    public static let descriptor = FeatureDescriptor(
        id: .cursorRestore,
        title: "Restore League Cursor",
        offSubtitle: nil,
        permissions: [.accessibility],
        enableConfirmation: EnableConfirmation(
            title: "Turn on Restore League Cursor?",
            message: Text.alertMessage,
            confirmTitle: "Turn On",
            cancelTitle: "Cancel",
        ),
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
            options: [],
            activity: status == .stopped ? .attention : .idle,
        )
    }
}

// MARK: - Private

private extension CursorRestoreMenuText {

    enum Text {

        static let explainer = "Experimental · presses A when the cursor resets"
        static let alertMessage = """
            Experimental. When the League cursor turns into the Mac arrow over the game window, this app sends \
            one fake "A" key press to the game to bring it back. Riot's anti-cheat stance on that is unknown: \
            use it at your own risk.

            It presses the key in the A position: on AZERTY that is Q, and if you rebound attack-move the press \
            does whatever that key does in your setup. Your next left click becomes attack-move, and the press \
            may type "a" if chat is open.
            """
        static let watching = "Watching the cursor · presses A when it turns into the arrow"
        static let stopped = "Stopped · pressing A didn't bring the League cursor back"
        static let stoppedWarning = "⚠︎ Cursor Restore stopped after 3 tries · Try Again"
        static let background = "Paused while the game is in the background"
        static let lobby = "Works when the match starts"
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
