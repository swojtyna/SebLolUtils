/// Public process metadata at one moment: what is running and what is frontmost. Built by the System adapter.
public struct RunningAppsSnapshot: Equatable, Sendable {

    /// One entry per running process; the same bundle id may appear more than once (two instances).
    public let runningBundleIDs: [String]
    public let frontmostBundleID: String?

    public init(runningBundleIDs: [String], frontmostBundleID: String?) {
        self.runningBundleIDs = runningBundleIDs
        self.frontmostBundleID = frontmostBundleID
    }
}
