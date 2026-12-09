/// Everything a feature needs to decide whether it should be changing the system right now. Built by `FeatureHost`
/// and handed to `Feature.reconcile(_:)` on every change (level-triggered).
public struct FeatureContext: Equatable, Sendable {

    public var league: LeagueState
    public var policy: ActivationPolicy
    /// The user's wish (settings).
    public var isEnabled: Bool
    /// Every permission in the feature's descriptor is granted.
    public var hasPermissions: Bool
    public var isSleeping: Bool
    public var isSessionActive: Bool
    public var isTerminating: Bool

    public init(
        league: LeagueState = LeagueState(match: .notRunning, isClientOpen: false),
        policy: ActivationPolicy = .whileFrontmost,
        isEnabled: Bool = false,
        hasPermissions: Bool = true,
        isSleeping: Bool = false,
        isSessionActive: Bool = true,
        isTerminating: Bool = false,
    ) {
        self.league = league
        self.policy = policy
        self.isEnabled = isEnabled
        self.hasPermissions = hasPermissions
        self.isSleeping = isSleeping
        self.isSessionActive = isSessionActive
        self.isTerminating = isTerminating
    }

    // MARK: - Public

    /// The feature should hold its change now; otherwise it gives everything back.
    public var isDesired: Bool {
        isEnabled && hasPermissions && league.match.isActive(under: policy) && !isSleeping && isSessionActive
            && !isTerminating
    }

    /// For features that act on the game's window or input: desired AND the match is frontmost, whatever the
    /// activation policy (ADR-015, ADR-020, ADR-022).
    public var isDesiredWhileFrontmost: Bool {
        isDesired && league.match == .frontmost
    }
}
