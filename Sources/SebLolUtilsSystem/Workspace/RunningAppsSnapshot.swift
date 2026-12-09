import SebLolUtilsCore

/// Adapter-local view of the process list, reduced to what game detection needs.
/// (Core has no snapshot type yet; if M2 adds `RunningAppsSnapshot` + `gameState(from:)` this one goes away.)
struct RunningAppsSnapshot: Equatable, Sendable {

    // MARK: - Properties

    let runningBundleIDs: Set<String>
    let frontmostBundleID: String?

    // MARK: - Public

    /// Frontmost wins over running; a frontmost id that is not in the running set still counts (the workspace can
    /// report activation before the launch shows up in `runningApplications`).
    nonisolated func gameState(of bundleID: String) -> GameState {
        if frontmostBundleID == bundleID {
            return .frontmost
        }
        return runningBundleIDs.contains(bundleID) ? .background : .notRunning
    }
}
