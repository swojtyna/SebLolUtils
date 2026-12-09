import SebLolUtilsCore
import Testing

@Suite("App controller: risk alert before a feature is first turned on")
struct AppControllerEnableConfirmationTests {

    private static let alert = EnableConfirmation(
        title: "Turn on?",
        message: "Risky.",
        confirmTitle: "Turn On",
        cancelTitle: "Cancel",
    )

    @Test("Cancel: the feature stays off and no permission is asked for")
    func cancelKeepsOff() {
        let shell = SpyAppShell()
        shell.confirms = false
        let settings = FakeSettingsStore()
        let service = FakePermissionService()
        let sut = makeSUT(settings: settings, shell: shell, service: service)

        sut.perform(.toggle(.cursorRestore))

        #expect(shell.confirmations == [Self.alert])
        #expect(!settings.isEnabled(.cursorRestore))
        #expect(!settings.hasConfirmed(.cursorRestore))
        #expect(service.requests.isEmpty)
    }

    @Test("Turn On: the feature is on; later toggles never show the alert again")
    func confirmOnce() {
        let shell = SpyAppShell()
        let settings = FakeSettingsStore()
        let sut = makeSUT(settings: settings, shell: shell)

        sut.perform(.toggle(.cursorRestore))
        let enabled = settings.isEnabled(.cursorRestore)
        sut.perform(.toggle(.cursorRestore))
        sut.perform(.toggle(.cursorRestore))

        #expect(enabled)
        #expect(settings.isEnabled(.cursorRestore))
        #expect(settings.hasConfirmed(.cursorRestore))
        #expect(shell.confirmations.count == 1)
    }

    @Test("A feature without a risk alert turns on at once")
    func noAlert() {
        let shell = SpyAppShell()
        let settings = FakeSettingsStore()
        let sut = makeSUT(settings: settings, shell: shell, confirmation: nil)

        sut.perform(.toggle(.cursorRestore))

        #expect(shell.confirmations.isEmpty)
        #expect(settings.isEnabled(.cursorRestore))
    }
}

// MARK: - Helpers

private extension AppControllerEnableConfirmationTests {

    func makeSUT(
        settings: FakeSettingsStore,
        shell: SpyAppShell,
        service: FakePermissionService = FakePermissionService(),
        confirmation: EnableConfirmation? = alert,
    ) -> AppController {
        let feature = FakeFeature(.cursorRestore, permissions: [.accessibility], confirmation: confirmation)
        let host = FeatureHost(
            features: [feature],
            game: FakeGameMonitor(),
            system: FakeSystemEvents(),
            settings: settings,
            permissions: PermissionMonitor(service: service, timer: FakeTimer()),
        )
        let sut = AppController(environment: AppEnvironment(
            features: host,
            settings: settings,
            loginItem: FakeLoginItemService(),
            shell: shell,
            info: AppInfo(version: "0.2.0", build: "1", osVersion: "26", architecture: "arm64"),
            processes: FakeProcessSnapshotSource(),
        ))
        sut.launch()
        return sut
    }
}
