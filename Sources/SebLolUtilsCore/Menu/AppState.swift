/// Everything the menu shows, as one value. Feature-agnostic: features come as rows from the `FeatureHost`.
public struct AppState: Equatable, Sendable {

    public var league: LeagueState
    /// Registered features in menu order.
    public var features: [FeatureRowState]
    public var loginItemStatus: LoginItemStatus
    /// The last Launch at Login change threw.
    public var loginItemFailed: Bool

    public init(
        league: LeagueState = LeagueState(match: .notRunning, isClientOpen: false),
        features: [FeatureRowState] = [],
        loginItemStatus: LoginItemStatus = .notRegistered,
        loginItemFailed: Bool = false,
    ) {
        self.league = league
        self.features = features
        self.loginItemStatus = loginItemStatus
        self.loginItemFailed = loginItemFailed
    }
}
