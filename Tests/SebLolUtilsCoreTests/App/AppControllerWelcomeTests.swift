import SebLolUtilsCore
import Testing

@Suite("App controller: welcome window")
struct AppControllerWelcomeTests {

    @Test("First launch: shown once and remembered")
    func firstLaunch() {
        let shell = SpyAppShell()
        let settings = FakeSettingsStore()
        let sut = makeSUT(settings: settings, shell: shell)

        sut.launch()
        sut.launch()

        #expect(shell.welcomes == [.standard])
        #expect(settings.hasSeenWelcome)
    }

    @Test("Later launches: not shown")
    func laterLaunch() {
        let shell = SpyAppShell()
        let settings = FakeSettingsStore()
        settings.hasSeenWelcome = true
        let sut = makeSUT(settings: settings, shell: shell)

        sut.launch()

        #expect(shell.welcomes.isEmpty)
    }

    @Test("Opened again while running: shown every time")
    func reopened() {
        let shell = SpyAppShell()
        let settings = FakeSettingsStore()
        settings.hasSeenWelcome = true
        let sut = makeSUT(settings: settings, shell: shell)
        sut.launch()

        sut.reopened()
        sut.reopened()

        #expect(shell.welcomes.count == 2)
    }
}

// MARK: - Helpers

private extension AppControllerWelcomeTests {

    func makeSUT(settings: FakeSettingsStore, shell: SpyAppShell) -> AppController {
        let host = FeatureHost(
            features: [FakeFeature(.rawMouse)],
            game: FakeGameMonitor(),
            system: FakeSystemEvents(),
            settings: settings,
            permissions: PermissionMonitor(service: FakePermissionService(), timer: FakeTimer()),
        )
        return AppController(environment: AppEnvironment(
            features: host,
            settings: settings,
            loginItem: FakeLoginItemService(),
            shell: shell,
            info: AppInfo(version: "0.2.0", build: "1", osVersion: "26", architecture: "arm64"),
            processes: FakeProcessSnapshotSource(),
        ))
    }
}
