/// Everything the menu shows, as one value. The app assembles it from the controller and services.
public struct AppState: Equatable, Sendable {

    public var league: LeagueState
    /// The user's wish (settings), kept even while the feature fails.
    public var isRawMouseEnabled: Bool
    public var rawMouseStatus: RawMouseStatus
    public var loginItemStatus: LoginItemStatus
    /// The last Launch at Login change threw.
    public var loginItemFailed: Bool
    public var recoveryNotice: RecoveryNotice?

    public init(
        league: LeagueState = LeagueState(match: .notRunning, isClientOpen: false),
        isRawMouseEnabled: Bool = false,
        rawMouseStatus: RawMouseStatus = .off,
        loginItemStatus: LoginItemStatus = .notRegistered,
        loginItemFailed: Bool = false,
        recoveryNotice: RecoveryNotice? = nil,
    ) {
        self.league = league
        self.isRawMouseEnabled = isRawMouseEnabled
        self.rawMouseStatus = rawMouseStatus
        self.loginItemStatus = loginItemStatus
        self.loginItemFailed = loginItemFailed
        self.recoveryNotice = recoveryNotice
    }
}
