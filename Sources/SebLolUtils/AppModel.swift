import AppKit
import Observation
import SebLolUtilsCore
import SebLolUtilsSystem

/// Composition root: the only place that builds System adapters. Exposes the menu as data and forwards clicks.
/// No decisions here; they live in `AppController`, `FeatureHost` and the features (Core, tested).
@Observable
final class AppModel {

    // MARK: - Properties

    private(set) var menu: MenuModel
    @ObservationIgnored private let controller: AppController
    @ObservationIgnored private var menuTrackingObserver: (any NSObjectProtocol)?
    @ObservationIgnored private let reopenSignal = DistributedReopenSignal(bundleID: bundleID)

    // MARK: - Lifecycle

    init() {
        controller = Self.makeController()
        menu = MenuModel(state: controller.state)
        controller.onChange = { [weak self] in self?.render() }
    }

    // MARK: - Public

    static var bundleID: String {
        Bundle.main.bundleIdentifier ?? Constants.fallbackBundleID
    }

    func launch() {
        controller.launch()
        observeMenuTracking()
        reopenSignal.onReopen = { [weak self] in self?.controller.reopened() }
        reopenSignal.listen()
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

    static func makeController() -> AppController {
        let shared = makeSharedAdapters()
        let settings = UserDefaultsSettingsStore(defaults: .standard)
        let host = FeatureHost(
            features: makeFeatures(shared),
            game: shared.game,
            system: shared.systemEvents.child(),
            settings: settings,
            permissions: makePermissionMonitor(),
        )
        return AppController(environment: AppEnvironment(
            features: host,
            settings: settings,
            loginItem: SMAppServiceLoginItem(),
            shell: AppKitShell(),
            info: makeAppInfo(),
            processes: WorkspaceProcessSnapshotSource(),
            relaunchedFor: PermissionRelaunch.permissions(in: CommandLine.arguments),
        ))
    }

    /// Live reads on both macOS change notifications, and polls while a feature waits (.ai/research/permissions.md).
    static func makePermissionMonitor() -> PermissionMonitor {
        PermissionMonitor(
            service: TCCPermissionService(),
            timer: DispatchRepeatingTimer(),
            signals: [AccessibilityChangeSignal(), TCCChangeSignal()],
        )
    }

    /// Order inside each menu group (`FeatureDescriptor.group`). A new feature adds its assembly here (one line).
    static func makeFeatures(_ shared: SharedAdapters) -> [any Feature] {
        [
            RawMouseAssembly.make(shared),
            CursorLockAssembly.make(shared),
            HotCornersAssembly.make(shared),
            ShakeToLocateAssembly.make(shared),
            CursorRestoreAssembly.make(shared),
        ] + SystemShortcutsAssembly.make(shared)
    }

    static func makeSharedAdapters() -> SharedAdapters {
        let applicationSupport = try? JSONFileJournal<RecoveryRecord>.defaultDirectory(bundleID: bundleID)
        return SharedAdapters(
            bundleID: bundleID,
            game: WorkspaceGameMonitor(),
            systemEvents: SystemEventsFanout(source: WorkspaceSystemEvents()),
            termination: TerminationLeases(guard: ProcessInfoTerminationGuard()),
            clock: SystemClock(),
            journalDirectory: applicationSupport ?? makeTemporaryJournalDirectory(),
            persistentJournalDirectory: applicationSupport,
        )
    }

    /// The per-user temp dir: survives a crash within the same boot, which is all boot-scoped recovery acts on. Never
    /// used for persistent journals.
    static func makeTemporaryJournalDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(bundleID, isDirectory: true)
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

    /// Permissions and the login item status can change in System Settings without any notification: re-read them
    /// whenever a menu of this app opens (the only menus a menu bar app has are its own).
    func observeMenuTracking() {
        menuTrackingObserver = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification,
            object: nil,
            queue: .main,
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.controller.menuWillOpen() }
        }
    }
}
