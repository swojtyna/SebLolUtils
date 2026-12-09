/// What is running for the current user, read-only: bundle ids of apps and executable paths of every process
/// (agents without a bundle, like a LaunchAgent binary, have only a path). Used for diagnostic and conflict hints.
public struct ProcessSnapshot: Equatable, Sendable {

    public let bundleIDs: Set<String>
    public let executablePaths: Set<String>

    public init(bundleIDs: Set<String> = [], executablePaths: Set<String> = []) {
        self.bundleIDs = bundleIDs
        self.executablePaths = executablePaths
    }
}
