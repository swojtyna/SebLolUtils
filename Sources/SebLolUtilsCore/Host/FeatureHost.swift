/// Drives every registered `Feature`: builds each one's `FeatureContext` from the game, system events and settings,
/// runs launch recovery for all before anything else, reconciles all on every change, and shuts all down on quit.
/// The only subscriber of the game monitor; reports through `onChange` after the features have reconciled.
@MainActor
public final class FeatureHost {

    // MARK: - Properties

    /// Called after a feature or anything in its context changed.
    public var onChange: (() -> Void)?

    private let features: [any Feature]
    private let game: any GameMonitor
    private let system: any SystemEvents
    private let settings: any SettingsStore
    private var isSleeping = false
    private var isSessionActive = true
    private var isTerminating = false
    private var isLaunched = false

    // MARK: - Lifecycle

    /// - Parameter system: a child of the app's `SystemEventsFanout`.
    public init(
        features: [any Feature],
        game: any GameMonitor,
        system: any SystemEvents,
        settings: any SettingsStore,
    ) {
        self.features = features
        self.game = game
        self.system = system
        self.settings = settings
    }

    // MARK: - Public

    public var league: LeagueState {
        game.state
    }

    public var policy: ActivationPolicy {
        settings.activationPolicy
    }

    /// Registered features in menu order.
    public var rows: [FeatureRowState] {
        features.map { feature in
            let context = context(for: feature)
            return FeatureRowState(
                descriptor: feature.descriptor,
                isEnabled: context.isEnabled,
                presentation: feature.presentation(for: context),
            )
        }
    }

    /// Every feature's recovery first, then subscriptions, then one reconcile of all.
    public func launch() {
        guard !isLaunched else {
            return
        }
        isLaunched = true
        features.forEach { $0.launch(context(for: $0)) }
        subscribe()
        reconcileAll()
    }

    public func toggle(_ id: FeatureID) {
        guard let feature = feature(id) else {
            return
        }
        settings.setEnabled(!settings.isEnabled(id), for: id)
        feature.reconcile(context(for: feature))
    }

    public func perform(_ command: FeatureCommand, on id: FeatureID) {
        feature(id)?.perform(command)
    }

    /// Quit and signal paths: every feature restores, whatever an earlier one did. Safe to call more than once.
    public func shutdown() {
        guard !isTerminating else {
            return
        }
        isTerminating = true
        features.forEach { $0.shutdown() }
    }

    public func diagnostics() -> [String] {
        features.flatMap { $0.diagnostics() }
    }
}

// MARK: - Private

private extension FeatureHost {

    func feature(_ id: FeatureID) -> (any Feature)? {
        features.first { $0.descriptor.id == id }
    }

    func context(for feature: any Feature) -> FeatureContext {
        FeatureContext(
            league: game.state,
            policy: settings.activationPolicy,
            isEnabled: settings.isEnabled(feature.descriptor.id),
            hasPermissions: true,
            isSleeping: isSleeping,
            isSessionActive: isSessionActive,
            isTerminating: isTerminating,
        )
    }

    func subscribe() {
        features.forEach { $0.onChange = { [weak self] in self?.onChange?() } }
        game.onChange = { [weak self] _ in self?.changed() }
        system.onEvent = { [weak self] event in self?.handle(event) }
    }

    func handle(_ event: SystemEvent) {
        switch event {
        case .willSleep:
            isSleeping = true
        case .didWake:
            isSleeping = false
        case .sessionResigned:
            isSessionActive = false
        case .sessionActivated:
            isSessionActive = true
        }
        changed()
    }

    func changed() {
        reconcileAll()
        onChange?()
    }

    func reconcileAll() {
        features.forEach { $0.reconcile(context(for: $0)) }
    }
}
