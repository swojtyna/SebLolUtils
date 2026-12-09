/// Public process metadata at one moment: what is running and what is frontmost. Built by the System adapter.
public struct RunningAppsSnapshot: Equatable, Sendable {

    /// One entry per running process; the same bundle id may appear more than once (two instances).
    public let runningBundleIDs: [String]
    public let frontmostBundleID: String?

    public init(runningBundleIDs: [String], frontmostBundleID: String?) {
        self.runningBundleIDs = runningBundleIDs
        self.frontmostBundleID = frontmostBundleID
    }

    /// Pure snapshot from what the workspace reports when `change` arrives: an app that just terminated is excluded by
    /// pid, and the app named by an activation counts as frontmost.
    public init(running: [RunningApp], frontmost: RunningApp?, change: WorkspaceChange) {
        let terminatedPID: Int32? = if case .terminated(let pid) = change { pid } else { nil }
        let activated: RunningApp? = if case .activated(let app) = change { app } else { nil }
        let isAlive = { (app: RunningApp) in !app.isTerminated && app.pid != terminatedPID }
        self.init(
            runningBundleIDs: running.filter(isAlive).compactMap(\.bundleID),
            frontmostBundleID: (activated ?? frontmost).flatMap { isAlive($0) ? $0.bundleID : nil },
        )
    }
}
