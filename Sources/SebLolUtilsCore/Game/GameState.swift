/// Where the League match client (`KnownBundleIDs.gameClient`) is. Lobby state lives in `LeagueState`.
public enum GameState: Equatable, Sendable, CaseIterable {

    case notRunning
    case background
    case frontmost

    // MARK: - Public

    public func isActive(under policy: ActivationPolicy) -> Bool {
        switch (self, policy) {
        case (.frontmost, _), (.background, .whileRunning):
            true
        case (.notRunning, _), (.background, .whileFrontmost):
            false
        }
    }
}
