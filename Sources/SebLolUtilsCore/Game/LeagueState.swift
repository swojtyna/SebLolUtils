/// What the menu and Raw Mouse know about League: the match client (`match`) and, separately, the lobby client.
public struct LeagueState: Equatable, Sendable {

    public let match: GameState
    public let isClientOpen: Bool

    // MARK: - Lifecycle

    public init(match: GameState, isClientOpen: Bool) {
        self.match = match
        self.isClientOpen = isClientOpen
    }

    /// Pure derivation from a snapshot. Follows what is running now, never launch/terminate counts.
    public init(snapshot: RunningAppsSnapshot) {
        let running = Set(snapshot.runningBundleIDs)
        let isFrontmost = snapshot.frontmostBundleID == KnownBundleIDs.gameClient
        if isFrontmost {
            match = .frontmost
        } else {
            match = running.contains(KnownBundleIDs.gameClient) ? .background : .notRunning
        }
        isClientOpen = running.contains(KnownBundleIDs.leagueClient)
    }
}
