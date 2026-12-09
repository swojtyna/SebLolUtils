/// The text "Copy Diagnostic Info" puts on the pasteboard for bug reports: app and League lines, then each feature's
/// own lines (`Feature.diagnostics()`, which carry no personal data).
public struct DiagnosticReport: Equatable, Sendable {

    public let info: AppInfo
    public let state: AppState
    public let policy: ActivationPolicy
    public let featureLines: [String]

    public init(info: AppInfo, state: AppState, policy: ActivationPolicy, featureLines: [String]) {
        self.info = info
        self.state = state
        self.policy = policy
        self.featureLines = featureLines
    }

    // MARK: - Public

    public var text: String {
        (headerLines + stateLines + featureLines).joined(separator: "\n") + "\n"
    }
}

// MARK: - Private

private extension DiagnosticReport {

    var headerLines: [String] {
        [
            "SebLolUtils \(info.version) (\(info.build))",
            "macOS: \(info.osVersion), \(info.architecture)",
        ]
    }

    var stateLines: [String] {
        [
            "Policy: \(policy.rawValue)",
            "League: match \(describe(state.league.match)), client \(state.league.isClientOpen ? "open" : "closed")",
            "Launch at Login: \(describe(state.loginItemStatus))\(state.loginItemFailed ? ", last change failed" : "")",
        ]
    }

    func describe(_ match: GameState) -> String {
        switch match {
        case .notRunning:
            "not running"
        case .background:
            "background"
        case .frontmost:
            "frontmost"
        }
    }

    func describe(_ status: LoginItemStatus) -> String {
        switch status {
        case .notRegistered:
            "not registered"
        case .enabled:
            "enabled"
        case .requiresApproval:
            "requires approval"
        case .notFound:
            "not found"
        }
    }
}
