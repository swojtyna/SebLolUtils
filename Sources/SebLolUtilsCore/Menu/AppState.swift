/// Everything the menu shows, as one value. Feature-agnostic: features come as rows from the `FeatureHost`.
public struct AppState: Equatable, Sendable {

    public var league: LeagueState
    /// Registered features in menu order.
    public var features: [FeatureRowState]
    public var loginItemStatus: LoginItemStatus
    /// Why the last Launch at Login change threw (short, for the menu); nil when it worked or nothing was tried.
    public var loginItemError: String?

    /// The last Launch at Login change threw.
    public var loginItemFailed: Bool {
        loginItemError != nil
    }

    public init(
        league: LeagueState = LeagueState(match: .notRunning, isClientOpen: false),
        features: [FeatureRowState] = [],
        loginItemStatus: LoginItemStatus = .notRegistered,
        loginItemError: String? = nil,
    ) {
        self.league = league
        self.features = features
        self.loginItemStatus = loginItemStatus
        self.loginItemError = loginItemError
    }
}
