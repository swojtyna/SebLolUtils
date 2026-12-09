import AppKit
import Observation
import SebLolUtilsCore
import SebLolUtilsSystem

/// Composition root: the only place that builds System adapters. Exposes the menu as data and forwards clicks.
/// No decisions here; they live in `AppController` and `RawMouseController` (Core, tested).
@Observable
final class AppModel {

    // MARK: - Properties

    private(set) var menu: MenuModel
    @ObservationIgnored private let controller: AppController
    @ObservationIgnored private var menuTrackingObserver: (any NSObjectProtocol)?

    // MARK: - Lifecycle

    init() {
        controller = Self.makeController()
        menu = MenuModel(state: controller.state)
        controller.onChange = { [weak self] in self?.render() }
    }

    // MARK: - Public

    func launch() {
        controller.launch()
        observeMenuTracking()
    }

    func perform(_ action: MenuAction) {
        controller.perform(action)
    }

    func shutdown() {
        controller.shutdown()
    }
}

// MARK: - Private

private extension AppModel {

    enum Constants {

        static let fallbackBundleID = "io.github.swojtyna.SebLolUtils"
    }

    static var bundleID: String {
        Bundle.main.bundleIdentifier ?? Constants.fallbackBundleID
    }

    static func makeController() -> AppController {
        let devices = IOHIDPointerDeviceService(log: OSLogSink(subsystem: bundleID, category: "HID"))
        let game = WorkspaceGameMonitor()
        let leases = TerminationLeases(guard: ProcessInfoTerminationGuard())
        let system = SystemEventsFanout(source: WorkspaceSystemEvents())
        return AppController(environment: AppEnvironment(
            rawMouse: makeRawMouse(
                devices: devices,
                game: game,
                system: system.child(),
                termination: leases.lease(),
            ),
            game: game,
            devices: devices,
            settings: UserDefaultsSettingsStore(defaults: .standard),
            loginItem: SMAppServiceLoginItem(),
            shell: AppKitShell(),
            info: makeAppInfo(),
        ))
    }

    static func makeRawMouse(
        devices: IOHIDPointerDeviceService,
        game: WorkspaceGameMonitor,
        system: any SystemEvents,
        termination: any TerminationGuard,
    ) -> RawMouseController {
        RawMouseController(environment: RawMouseEnvironment(
            devices: devices,
            game: game,
            system: system,
            store: makeRecoveryStore(),
            clock: SystemClock(),
            timer: DispatchRepeatingTimer(),
            termination: termination,
            logger: OSLogSink(subsystem: bundleID, category: "RawMouse"),
        ))
    }

    /// Application Support, or the per-user temp dir if it cannot be resolved: that survives a crash within the same
    /// boot, which is the only case recovery acts on.
    static func makeRecoveryStore() -> JSONFileRecoveryStore {
        let directory = (try? JSONFileRecoveryStore.defaultDirectory(bundleID: bundleID))
            ?? FileManager.default.temporaryDirectory.appendingPathComponent(bundleID, isDirectory: true)
        return JSONFileRecoveryStore(directory: directory)
    }

    static func makeAppInfo() -> AppInfo {
        let bundle = Bundle.main
        #if arch(arm64)
        let architecture = "arm64"
        #else
        let architecture = "x86_64"
        #endif
        return AppInfo(
            version: bundle.object(forInfoDictionaryKey: "SebLolUtilsFullVersion") as? String ?? "dev",
            build: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "dev",
            osVersion: ProcessInfo.processInfo.operatingSystemVersionString,
            architecture: architecture,
        )
    }

    func render() {
        let newMenu = MenuModel(state: controller.state)
        if newMenu != menu {
            menu = newMenu
        }
    }

    /// The login item status can change in System Settings without any notification: re-read it whenever a menu
    /// of this app opens (the only menus a menu bar app has are its own).
    func observeMenuTracking() {
        menuTrackingObserver = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification,
            object: nil,
            queue: .main,
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.controller.refresh() }
        }
    }
}
