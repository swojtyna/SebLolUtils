import SebLolUtilsCore
import Testing

@Suite("App controller: generic features")
struct AppControllerFeatureTests {

    private let info = AppInfo(version: "0.2.0", build: "1", osVersion: "Version 26.7", architecture: "arm64")

    @Test("Allow… opens System Settings; a grant found later restores everything and relaunches, marked")
    func grantRelaunches() {
        let feature = FakeFeature(.cursorLock, title: "Cursor Lock", permissions: [.accessibility])
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .cursorLock)
        let service = FakePermissionService()
        let shell = SpyAppShell()
        var shutDownBeforeRelaunch = false
        shell.onTerminate = { shutDownBeforeRelaunch = feature.calls.last == .shutdown }
        let sut = makeSUT(feature, settings: settings, service: service, shell: shell)
        sut.launch()
        let waiting = sut.state.features.first?.isWaitingForPermission

        sut.perform(.grantPermission(.accessibility))
        service.granted = [.accessibility]
        sut.menuWillOpen()
        sut.menuWillOpen()

        #expect(waiting == true)
        #expect(service.openedSettings == [.accessibility])
        #expect(shutDownBeforeRelaunch)
        #expect(shell.relaunchArguments == [["--relaunched-for-permissions", "accessibility"]])
    }

    @Test("A copy relaunched for that grant never relaunches again: it shows the relaunch row")
    func noRelaunchLoop() {
        let feature = FakeFeature(.cursorLock, title: "Cursor Lock", permissions: [.accessibility])
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .cursorLock)
        let service = FakePermissionService()
        let shell = SpyAppShell()
        let sut = makeSUT(feature, settings: settings, service: service, shell: shell, relaunchedFor: [.accessibility])
        sut.launch()

        service.granted = [.accessibility]
        sut.menuWillOpen()

        #expect(shell.relaunched == 0)
        #expect(sut.state.features.first?.isWaitingForRelaunch == true)
    }

    @Test("Copy Diagnostic Info names the known third-party tools that are running")
    func diagnosticsNameRunningTools() {
        let shell = SpyAppShell()
        let processes = FakeProcessSnapshotSource(ProcessSnapshot(bundleIDs: ["com.lujjjh.LinearMouse"]))
        let sut = makeSUT(FakeFeature(.hotCorners), settings: FakeSettingsStore(), shell: shell, processes: processes)
        sut.launch()

        sut.perform(.copyDiagnostics)

        #expect(shell.copied.first?.contains("Other tools running: LinearMouse\n") == true)
    }

    @Test("Feature commands and toggles are routed by id; diagnostics carry the feature's lines")
    func routing() {
        let feature = FakeFeature(.hotCorners)
        feature.diagnosticLines = ["Hot Corners: off"]
        let settings = FakeSettingsStore()
        let shell = SpyAppShell()
        let sut = makeSUT(feature, settings: settings, shell: shell)
        sut.launch()

        sut.perform(.toggle(.hotCorners))
        sut.perform(.feature(.hotCorners, .retry))
        sut.perform(.copyDiagnostics)

        #expect(settings.isEnabled(.hotCorners))
        #expect(feature.calls.last == .perform(.retry))
        #expect(shell.copied.first?.hasSuffix("Hot Corners: off\n") == true)
    }
}

// MARK: - Helpers

private extension AppControllerFeatureTests {

    func makeSUT(
        _ feature: FakeFeature,
        settings: FakeSettingsStore,
        service: FakePermissionService = FakePermissionService(),
        shell: SpyAppShell = SpyAppShell(),
        processes: FakeProcessSnapshotSource = FakeProcessSnapshotSource(),
        relaunchedFor: Set<Permission> = [],
    ) -> AppController {
        let host = FeatureHost(
            features: [feature],
            game: FakeGameMonitor(),
            system: FakeSystemEvents(),
            settings: settings,
            permissions: PermissionMonitor(service: service, timer: FakeTimer()),
        )
        return AppController(environment: AppEnvironment(
            features: host,
            settings: settings,
            loginItem: FakeLoginItemService(),
            shell: shell,
            info: info,
            processes: processes,
            relaunchedFor: relaunchedFor,
        ))
    }
}
