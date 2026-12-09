public enum PermissionStatus: Equatable, Sendable {

    case granted
    /// Not granted, turned off, never asked, or an entry left over from an older build (System Settings shows it on,
    /// but macOS ties it to the old code signature).
    case denied
    /// Granted in System Settings after this process read it: the process keeps its first answer, so only a fresh
    /// launch can use the grant (.ai/research/permissions.md).
    case needsRelaunch

    // MARK: - Lifecycle

    /// - Parameters:
    ///   - atLaunch: what this process read when it started; the event tap and the key poster live with this answer.
    ///   - live: what a fresh process reads now (the truth in System Settings).
    public init(atLaunch: TCCAccess, live: TCCAccess) {
        switch (atLaunch, live) {
        case (.granted, .granted):
            self = .granted
        case (_, .granted):
            self = .needsRelaunch
        default:
            self = .denied
        }
    }

    // MARK: - Public

    public var diagnosticName: String {
        switch self {
        case .granted:
            "granted"
        case .denied:
            "denied"
        case .needsRelaunch:
            "needs relaunch"
        }
    }
}
