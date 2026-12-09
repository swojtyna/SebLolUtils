/// Wires the menu to the features: assembles `AppState`, runs launch (recovery first, login item reconcile) and
/// performs `MenuAction`s. The app's composition root builds it and only renders `MenuModel(state:)`.
@MainActor
public final class AppController {

    // MARK: - Properties

    public private(set) var state = AppState()
    /// Called after `state` changed.
    public var onChange: (() -> Void)?

    private let env: AppEnvironment
    private var loginItemFailed = false
    private var isLaunched = false
    private var isShutDown = false

    // MARK: - Lifecycle

    public init(environment: AppEnvironment) {
        env = environment
        state = makeState()
    }

    // MARK: - Public

    /// Raw Mouse launch recovery runs before anything else can write; then the login item is reconciled.
    public func launch() {
        guard !isLaunched else {
            return
        }
        isLaunched = true
        env.rawMouse.setPolicy(env.settings.activationPolicy)
        env.rawMouse.setEnabled(env.settings.isEnabled(.rawMouse))
        env.rawMouse.launch()
        observe()
        if let command = LoginItemCommand.reconcile(wish: env.settings.launchAtLogin, status: env.loginItem.status) {
            run(command)
        }
        refresh()
    }

    public func perform(_ action: MenuAction) {
        switch action {
        case .toggleRawMouse:
            toggleRawMouse()
        case .toggleLaunchAtLogin:
            toggleLaunchAtLogin()
        case .restoreNow:
            env.rawMouse.restoreNow()
        case .retry:
            env.rawMouse.retry()
        case .openLoginItemsSettings:
            env.loginItem.openSystemSettingsLoginItems()
        case .copyDiagnostics:
            env.shell.copyToPasteboard(diagnosticReport().text)
        case .about:
            env.shell.showAboutPanel()
        case .quit:
            shutdown()
            env.shell.terminate()
        }
        refresh()
    }

    /// Quit, `applicationWillTerminate` and signal paths. Safe to call more than once.
    public func shutdown() {
        guard !isShutDown else {
            return
        }
        isShutDown = true
        env.rawMouse.shutdown()
    }

    /// Re-reads values nobody publishes (login item status can change in System Settings).
    public func refresh() {
        let newState = makeState()
        guard newState != state else {
            return
        }
        state = newState
        onChange?()
    }

    public func diagnosticReport() -> DiagnosticReport {
        let readings = env.devices.currentDevices().map {
            DeviceReading(device: $0, acceleration: env.devices.acceleration(of: $0.id))
        }
        return DiagnosticReport(
            info: env.info,
            state: makeState(),
            policy: env.rawMouse.policy,
            systemAcceleration: env.devices.systemAcceleration(),
            devices: readings,
        )
    }
}

// MARK: - Private

private extension AppController {

    /// The controller subscribed to the game monitor in `launch()`; the menu listens after it, so Raw Mouse
    /// reconciles first and the menu then shows the result.
    func observe() {
        env.rawMouse.onChange = { [weak self] in self?.refresh() }
        let rawMouseListener = env.game.onChange
        env.game.onChange = { [weak self] league in
            rawMouseListener?(league)
            self?.refresh()
        }
    }

    func toggleRawMouse() {
        let enabled = !env.settings.isEnabled(.rawMouse)
        env.settings.setEnabled(enabled, for: .rawMouse)
        env.rawMouse.setEnabled(enabled)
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
            loginItemFailed = false
        } catch {
            loginItemFailed = true
        }
    }

    func makeState() -> AppState {
        AppState(
            league: env.game.state,
            isRawMouseEnabled: env.settings.isEnabled(.rawMouse),
            rawMouseStatus: env.rawMouse.status,
            loginItemStatus: env.loginItem.status,
            loginItemFailed: loginItemFailed,
            recoveryNotice: env.rawMouse.recoveryNotice,
        )
    }
}
