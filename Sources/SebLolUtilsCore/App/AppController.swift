/// Wires the menu to the feature host: assembles `AppState`, runs launch (feature recovery first, then the login
/// item reconcile) and performs `MenuAction`s. The app's composition root builds it and only renders `MenuModel(state:)`.
@MainActor
public final class AppController {

    // MARK: - Properties

    public private(set) var state = AppState()
    /// Called after `state` changed.
    public var onChange: (() -> Void)?

    private let env: AppEnvironment
    private var loginItemError: String?
    private var isLaunched = false
    private var isShutDown = false

    // MARK: - Lifecycle

    public init(environment: AppEnvironment) {
        env = environment
        state = makeState()
    }

    // MARK: - Public

    /// Feature launch recovery runs before anything else can write; then the login item is reconciled; then the
    /// welcome window on the very first launch.
    public func launch() {
        guard !isLaunched else {
            return
        }
        isLaunched = true
        env.features.onChange = { [weak self] in self?.refresh() }
        env.features.launch()
        if let command = LoginItemCommand.reconcile(wish: env.settings.launchAtLogin, status: env.loginItem.status) {
            run(command)
        }
        refresh()
        showWelcomeIfNeeded(.launch)
    }

    /// The user opened the app again while this copy runs (the second copy told us and quit).
    public func reopened() {
        showWelcomeIfNeeded(.reopened)
    }

    public func perform(_ action: MenuAction) {
        switch action {
        case .toggle(let id):
            toggle(id)
        case let .feature(id, command):
            env.features.perform(command, on: id)
        case .grantPermission(let permission):
            env.features.openSettings(for: permission)
        case .toggleLaunchAtLogin:
            toggleLaunchAtLogin()
        case .openLoginItemsSettings:
            env.loginItem.openSystemSettingsLoginItems()
        case .copyDiagnostics:
            env.shell.copyToPasteboard(diagnosticReport().text)
        case .about:
            env.shell.showAboutPanel()
        case .quit, .relaunch:
            quit(relaunching: action == .relaunch)
        }
        refresh()
    }

    /// Quit, `applicationWillTerminate` and signal paths. Safe to call more than once.
    public func shutdown() {
        guard !isShutDown else {
            return
        }
        isShutDown = true
        env.features.shutdown()
    }

    /// A menu of this app opens: re-read what System Settings can change without telling anyone (permissions,
    /// login item status).
    public func menuWillOpen() {
        env.features.refreshPermissions()
        refresh()
    }

    /// Re-reads values nobody publishes (login item status can change in System Settings). A permission granted while
    /// the app runs relaunches it here, through the normal quit path so every feature restores first.
    public func refresh() {
        let newState = makeState()
        guard newState != state else {
            return
        }
        state = newState
        onChange?()
        relaunchIfGrantNeedsIt()
    }

    public func diagnosticReport() -> DiagnosticReport {
        DiagnosticReport(
            info: env.info,
            state: makeState(),
            policy: env.features.policy,
            featureLines: env.features.diagnostics(),
            runningTools: ThirdPartyTools.running(in: env.processes.snapshot()),
        )
    }
}

// MARK: - Private

private extension AppController {

    /// Everything is restored before the process ends.
    func quit(relaunching: Bool) {
        shutdown()
        if relaunching {
            env.shell.relaunch(arguments: [])
        } else {
            env.shell.terminate()
        }
    }

    /// macOS applies a grant only to a fresh launch (.ai/research/permissions.md). At most once per permission: a copy
    /// relaunched for it shows the relaunch row instead (`PermissionRelaunch`).
    func relaunchIfGrantNeedsIt() {
        guard isLaunched, !isShutDown,
              let permissions = PermissionRelaunch.permissions(toRelaunchFor: state.features, after: env.relaunchedFor)
        else {
            return
        }
        shutdown()
        env.shell.relaunch(arguments: PermissionRelaunch.arguments(for: permissions))
    }

    func toggle(_ id: FeatureID) {
        if isConfirmed(turningOn: id) {
            env.features.toggle(id)
        }
    }

    /// Turning a feature on asks its `EnableConfirmation` first, once; turning off never asks.
    func isConfirmed(turningOn id: FeatureID) -> Bool {
        guard !env.settings.isEnabled(id), !env.settings.hasConfirmed(id),
              let confirmation = env.features.rows.first(where: { $0.descriptor.id == id })?.descriptor
              .enableConfirmation
        else {
            return true
        }
        guard env.shell.confirm(confirmation) else {
            return false
        }
        env.settings.setConfirmed(id)
        return true
    }

    func showWelcomeIfNeeded(_ trigger: WelcomeTrigger) {
        guard WelcomePolicy.shouldShow(trigger, hasSeenWelcome: env.settings.hasSeenWelcome) else {
            return
        }
        env.settings.hasSeenWelcome = true
        env.shell.showWelcome(.standard)
    }

    func toggleLaunchAtLogin() {
        let command = LoginItemCommand.toggle(status: env.loginItem.status)
        env.settings.launchAtLogin = command == .register
        run(command)
    }

    func run(_ command: LoginItemCommand) {
        do {
            switch command {
            case .register:
                try env.loginItem.register()
            case .unregister:
                try env.loginItem.unregister()
            }
            loginItemError = nil
        } catch {
            loginItemError = LoginItemErrorText.short(error)
        }
    }

    func makeState() -> AppState {
        AppState(
            league: env.features.league,
            features: env.features.rows,
            loginItemStatus: env.loginItem.status,
            loginItemError: loginItemError,
        )
    }
}
