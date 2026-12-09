/// Drives every registered `Feature`: builds each one's `FeatureContext` from the game, system events and settings,
/// runs launch recovery for all before anything else, reconciles all on every change, and shuts all down on quit.
/// The only subscriber of the game monitor; reports through `onChange` after the features have reconciled.
/// Permissions: a feature whose declared permissions are not all granted sees `hasPermissions == false`; turning it
/// on asks macOS once per launch, and the monitor polls until the grant arrives. While a feature that needs a
/// permission is active the monitor keeps polling, so a revocation releases the feature and shows the warning row.
@MainActor
public final class FeatureHost {

    // MARK: - Properties

    /// Called after a feature or anything in its context changed.
    public var onChange: (() -> Void)?

    private let features: [any Feature]
    private let game: any GameMonitor
    private let system: any SystemEvents
    private let settings: any SettingsStore
    private let permissions: PermissionMonitor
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
        permissions: PermissionMonitor,
    ) {
        self.features = features
        self.game = game
        self.system = system
        self.settings = settings
        self.permissions = permissions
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
                missingPermissions: missingPermissions(of: feature),
                relaunchPermissions: missingPermissions(of: feature).filter(permissions.needsRelaunch.contains),
                stalePermissions: missingPermissions(of: feature).filter(permissions.staleHints.contains),
            )
        }
    }

    /// Every feature's recovery first, then subscriptions, then one reconcile of all.
    public func launch() {
        guard !isLaunched else {
            return
        }
        isLaunched = true
        permissions.track(features.reduce(into: []) { $0.formUnion($1.descriptor.permissions) })
        features.forEach { $0.launch(context(for: $0)) }
        subscribe()
        reconcileAll()
    }

    public func toggle(_ id: FeatureID) {
        guard let feature = feature(id) else {
            return
        }
        let enabled = !settings.isEnabled(id)
        settings.setEnabled(enabled, for: id)
        if enabled {
            permissions.request(feature.descriptor.permissions)
        }
        feature.reconcile(context(for: feature))
        updatePermissionWait()
    }

    /// The menu drops a stale-entry hint at once, since the user is about to change the setting again.
    public func openSettings(for permission: Permission) {
        permissions.openSettings(permission)
        changed()
    }

    /// Grants can change in System Settings without any notification: the app calls this when its menu opens.
    public func refreshPermissions() {
        if permissions.refresh() {
            changed()
        }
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
        permissions.wait(for: [])
        permissions.watch([])
        features.forEach { $0.shutdown() }
    }

    /// Each tracked permission's raw macOS answers first, then every feature's lines.
    public func diagnostics() -> [String] {
        permissions.diagnostics() + features.flatMap { $0.diagnostics() }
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
            hasPermissions: missingPermissions(of: feature).isEmpty,
            isSleeping: isSleeping,
            isSessionActive: isSessionActive,
            isTerminating: isTerminating,
        )
    }

    func missingPermissions(of feature: any Feature) -> [Permission] {
        Permission.allCases.filter { feature.descriptor.permissions.contains($0) && !permissions.granted.contains($0) }
    }

    func subscribe() {
        features.forEach { $0.onChange = { [weak self] in self?.onChange?() } }
        permissions.onChange = { [weak self] in self?.changed() }
        game.onChange = { [weak self] _ in self?.changed() }
        system.onEvent = { [weak self] event in self?.handle(event) }
    }

    func handle(_ event: SystemEvent) {
        switch event {
        case .willSleep:
            isSleeping = true
        case .didWake:
            isSleeping = false
            permissions.refresh()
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
        updatePermissionWait()
    }

    /// Polls only while an enabled feature waits for a permission or an active one uses it, never after shutdown.
    func updatePermissionWait() {
        guard !isTerminating else {
            return
        }
        let needed: Set<Permission> = features
            .filter { settings.isEnabled($0.descriptor.id) }
            .reduce(into: []) { $0.formUnion($1.descriptor.permissions) }
        let inUse: Set<Permission> = features
            .filter { context(for: $0).isDesired }
            .reduce(into: []) { $0.formUnion($1.descriptor.permissions) }
        permissions.wait(for: needed)
        permissions.watch(inUse)
    }
}
