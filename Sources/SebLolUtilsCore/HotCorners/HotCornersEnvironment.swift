/// Everything `HotCornersFeature` talks to.
@MainActor
public struct HotCornersEnvironment {

    public let corners: any HotCornerService
    public let dock: any DockRestarter
    /// nil when Application Support is unavailable: the feature then changes nothing (no temp-dir fallback, because a
    /// reboot would wipe the originals).
    public let journal: (any Journal<HotCornersRecord>)?
    public let termination: any TerminationGuard
    public let logger: any LogSink
    public let bootSessionID: String

    public init(
        corners: any HotCornerService,
        dock: any DockRestarter,
        journal: (any Journal<HotCornersRecord>)?,
        termination: any TerminationGuard,
        logger: any LogSink,
        bootSessionID: String,
    ) {
        self.corners = corners
        self.dock = dock
        self.journal = journal
        self.termination = termination
        self.logger = logger
        self.bootSessionID = bootSessionID
    }
}
