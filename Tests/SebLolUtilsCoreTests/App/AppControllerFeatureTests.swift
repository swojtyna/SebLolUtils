import SebLolUtilsCore
import Testing

@Suite("App controller: generic features")
struct AppControllerFeatureTests {

    private let info = AppInfo(version: "0.2.0", build: "1", osVersion: "Version 26.7", architecture: "arm64")

    @Test("Allow… opens System Settings at the permission; opening the menu picks up a grant")
    func permissions() {
        let feature = FakeFeature(.cursorLock, title: "Cursor Lock", permissions: [.accessibility])
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .cursorLock)
        let service = FakePermissionService()
        let sut = makeSUT(feature, settings: settings, service: service)
        sut.launch()
        let waiting = sut.state.features.first?.isWaitingForPermission

        sut.perform(.grantPermission(.accessibility))
        service.granted = [.accessibility]
        sut.menuWillOpen()

        #expect(waiting == true)
        #expect(service.openedSettings == [.accessibility])
        #expect(sut.state.features.first?.isWaitingForPermission == false)
        #expect(feature.lastContext?.hasPermissions == true)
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
        ))
    }
}
