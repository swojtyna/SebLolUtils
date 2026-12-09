import Foundation

/// Keeps `LeagueState` current. Workspace notifications call `update(_:)`; because minimizing or ⌘Tabbing out of a
/// fullscreen match posts no notification (GameClient stays frontmost), it also polls about once a second, only
/// while GameClient is running. The window list is read only while GameClient is frontmost.
@MainActor
public final class LeagueStateTracker {

    nonisolated public static let pollInterval: TimeInterval = 1

    // MARK: - Properties

    /// Called when an update or a poll tick changed `state`.
    public var onChange: ((LeagueState) -> Void)?
    public private(set) var state = LeagueState(match: .notRunning, isClientOpen: false)

    private let source: any LeagueProcessSource
    private let timer: any RepeatingTimer

    // MARK: - Lifecycle

    /// Reads the current state once; no `onChange` for it.
    public init(source: any LeagueProcessSource, timer: any RepeatingTimer) {
        self.source = source
        self.timer = timer
        state = evaluate(.other)
    }

    // MARK: - Public

    public func update(_ change: WorkspaceChange) {
        let newState = evaluate(change)
        guard newState != state else {
            return
        }
        state = newState
        onChange?(newState)
    }
}

// MARK: - Private

private extension LeagueStateTracker {

    func evaluate(_ change: WorkspaceChange) -> LeagueState {
        let snapshot = RunningAppsSnapshot(
            running: source.runningApps(),
            frontmost: source.frontmostApp(),
            change: change,
        )
        let isGameFrontmost = snapshot.frontmostBundleID == KnownBundleIDs.gameClient
        let windows = isGameFrontmost ? source.onScreenWindows() : []
        updateTimer(isGameRunning: snapshot.isGameRunning)
        return LeagueState(snapshot: snapshot, windows: windows)
    }

    func updateTimer(isGameRunning: Bool) {
        if isGameRunning, !timer.isRunning {
            timer.start(every: Self.pollInterval) { [weak self] in self?.update(.other) }
        } else if !isGameRunning, timer.isRunning {
            timer.stop()
        }
    }
}
