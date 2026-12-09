/// What the menu and Raw Mouse know about League: the match client (`match`) and, separately, the lobby client.
public struct LeagueState: Equatable, Sendable {

    public let match: GameState
    public let isClientOpen: Bool

    // MARK: - Lifecycle

    public init(match: GameState, isClientOpen: Bool) {
        self.match = match
        self.isClientOpen = isClientOpen
    }

    /// Pure derivation from a snapshot and the on-screen window list. Follows what is running now, never
    /// launch/terminate counts. The match is frontmost only while GameClient is frontmost *and* shows a window
    /// (`GameWindowVisibility`); a minimized or ⌘Tabbed-away match stays frontmost to macOS but counts as background.
    public init(snapshot: RunningAppsSnapshot, windows: [WindowEntry]) {
        let running = Set(snapshot.runningBundleIDs)
        let isFrontmost = snapshot.frontmostBundleID == KnownBundleIDs.gameClient
            && GameWindowVisibility.hasVisibleWindow(windows, pid: snapshot.frontmostPID)
        if isFrontmost {
            match = .frontmost
        } else {
            match = snapshot.isGameRunning ? .background : .notRunning
        }
        isClientOpen = running.contains(KnownBundleIDs.leagueClient)
    }
}
