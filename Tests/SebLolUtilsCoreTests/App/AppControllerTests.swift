import SebLolUtilsCore
import Testing

@Suite("App controller")
struct AppControllerTests {

    private let m1 = RawMouseFakes.m1
    private let info = AppInfo(version: "0.1.0", build: "1", osVersion: "Version 26.7", architecture: "arm64")

    @Test("Launch recovers first, then applies the persisted toggle")
    func launchRecoversThenApplies() {
        let fakes = RawMouseFakes(
            mice: [m1: -1],
            game: .frontmost,
            stored: RawMouseFakes.record([RawMouseFakes.entry(m1, original: 1_000)]),
        )
        let settings = InMemorySettingsStore()
        settings.setEnabled(true, for: .rawMouse)
        let sut = makeSUT(fakes, settings: settings)

        sut.launch()

        #expect(fakes.devices.writes.isEmpty)
        #expect(sut.state.rawMouseStatus == .active(deviceCount: 1))
        #expect(sut.state.isRawMouseEnabled)
        #expect(fakes.recorded == [RawMouseFakes.entry(m1, original: 1_000)])
    }

    @Test("Launch with the toggle off restores a crashed session and writes nothing else")
    func launchRestoresWhenOff() {
        let stored = RawMouseFakes.record([RawMouseFakes.entry(m1, original: 1_000)])
        let fakes = RawMouseFakes(mice: [m1: -1], stored: stored)
        let sut = makeSUT(fakes)

        sut.launch()

        #expect(fakes.devices.writes == [.write(1_000, m1.id)])
        #expect(sut.state.recoveryNotice == .restoredAfterCrash)
    }

    @Test(
        "Launch reconciles the login item with the wish",
        arguments: [
            (true, LoginItemStatus.notRegistered, LoginItemStatus.enabled),
            (false, .enabled, .notRegistered),
            (false, .notRegistered, .notRegistered),
            (true, .requiresApproval, .requiresApproval),
        ] as [(Bool, LoginItemStatus, LoginItemStatus)],
    )
    func launchReconcilesLoginItem(wish: Bool, before: LoginItemStatus, after: LoginItemStatus) {
        let settings = InMemorySettingsStore()
        settings.launchAtLogin = wish
        let sut = makeSUT(RawMouseFakes(), settings: settings, loginItem: FakeLoginItemService(status: before))

        sut.launch()

        #expect(sut.state.loginItemStatus == after)
    }

    @Test("Toggling Raw Mouse persists the wish and applies it during a match")
    func toggleRawMouse() {
        let fakes = RawMouseFakes(game: .frontmost)
        let settings = InMemorySettingsStore()
        let sut = makeSUT(fakes, settings: settings)
        sut.launch()

        sut.perform(.toggleRawMouse)

        #expect(settings.isEnabled(.rawMouse))
        #expect(fakes.devices.values[m1.id] == -1)
        #expect(sut.state.rawMouseStatus == .active(deviceCount: 1))
    }

    @Test("Toggling Raw Mouse off restores at once")
    func toggleRawMouseOff() {
        let fakes = RawMouseFakes(game: .frontmost)
        let settings = InMemorySettingsStore()
        settings.setEnabled(true, for: .rawMouse)
        let sut = makeSUT(fakes, settings: settings)
        sut.launch()

        sut.perform(.toggleRawMouse)

        #expect(!settings.isEnabled(.rawMouse))
        #expect(fakes.devices.values[m1.id] == RawMouseFakes.systemValue)
        #expect(sut.state.rawMouseStatus == .off)
    }

    @Test("Launch at Login toggle stores the wish and reports a failure until a change works")
    func toggleLoginItem() {
        let settings = InMemorySettingsStore()
        let loginItem = FakeLoginItemService()
        loginItem.failCalls = true
        let sut = makeSUT(RawMouseFakes(), settings: settings, loginItem: loginItem)
        sut.launch()

        sut.perform(.toggleLaunchAtLogin)
        let failed = sut.state.loginItemFailed
        loginItem.failCalls = false
        sut.perform(.toggleLaunchAtLogin)

        #expect(failed)
        #expect(settings.launchAtLogin)
        #expect(sut.state.loginItemStatus == .enabled)
        #expect(!sut.state.loginItemFailed)
    }

    @Test("Quit restores the mouse before the process ends")
    func quitRestoresFirst() {
        let fakes = RawMouseFakes(game: .frontmost)
        let settings = InMemorySettingsStore()
        settings.setEnabled(true, for: .rawMouse)
        let shell = SpyAppShell()
        let sut = makeSUT(fakes, settings: settings, shell: shell)
        sut.launch()
        var valueAtTerminate: Int32??
        shell.onTerminate = { valueAtTerminate = fakes.devices.values[m1.id] }

        sut.perform(.quit)

        #expect(valueAtTerminate == .some(RawMouseFakes.systemValue))
        #expect(shell.terminated == 1)
        #expect(fakes.recorded.isEmpty)
    }

    @Test("Shutting down twice writes once")
    func shutdownOnce() {
        let fakes = RawMouseFakes(game: .frontmost)
        let settings = InMemorySettingsStore()
        settings.setEnabled(true, for: .rawMouse)
        let sut = makeSUT(fakes, settings: settings)
        sut.launch()

        let writes = fakes.writes {
            sut.shutdown()
            sut.shutdown()
        }

        #expect(writes == [.write(RawMouseFakes.systemValue, m1.id)])
    }

    @Test("A lobby change reaches both Raw Mouse and the menu state")
    func gameChangesRefreshState() {
        let fakes = RawMouseFakes()
        let settings = InMemorySettingsStore()
        settings.setEnabled(true, for: .rawMouse)
        let sut = makeSUT(fakes, settings: settings)
        sut.launch()
        var changes = 0
        sut.onChange = { changes += 1 }

        fakes.game.send(LeagueState(match: .notRunning, isClientOpen: true))
        let lobby = sut.state.league
        fakes.game.send(.frontmost)

        #expect(lobby.isClientOpen)
        #expect(sut.state.rawMouseStatus == .active(deviceCount: 1))
        #expect(changes >= 2)
    }

    @Test("Raw Mouse never subscribes to the game monitor itself; the app routes each change to it, then the menu")
    func explicitGameRouting() {
        let fakes = RawMouseFakes()
        let rawMouse = RawMouseController(environment: fakes.environment)
        rawMouse.setEnabled(true)
        rawMouse.launch()
        let rawMouseSubscribed = fakes.game.onChange != nil
        let settings = InMemorySettingsStore()
        settings.setEnabled(true, for: .rawMouse)
        let sut = makeSUT(fakes, settings: settings, rawMouse: rawMouse)
        sut.launch()
        var statusAtFirstChange: RawMouseStatus?
        sut.onChange = { statusAtFirstChange = statusAtFirstChange ?? sut.state.rawMouseStatus }

        fakes.game.send(.frontmost)

        #expect(!rawMouseSubscribed)
        #expect(statusAtFirstChange == .active(deviceCount: 1))
    }

    @Test("Copy Diagnostic Info, About and Login Items go to the shell and the service")
    func shellActions() {
        let shell = SpyAppShell()
        let loginItem = FakeLoginItemService()
        let sut = makeSUT(RawMouseFakes(), loginItem: loginItem, shell: shell)
        sut.launch()

        sut.perform(.copyDiagnostics)
        sut.perform(.about)
        sut.perform(.openLoginItemsSettings)

        #expect(shell.copied == [sut.diagnosticReport().text])
        #expect(shell.copied.first?.contains("HIDMouseAcceleration = 98304") == true)
        #expect(shell.aboutShown == 1)
        #expect(loginItem.openedSystemSettings == 1)
    }

    @Test("Restore Now during a match releases and stays released")
    func restoreNow() {
        let fakes = RawMouseFakes(game: .frontmost)
        let settings = InMemorySettingsStore()
        settings.setEnabled(true, for: .rawMouse)
        let sut = makeSUT(fakes, settings: settings)
        sut.launch()

        sut.perform(.restoreNow)
        fakes.timer.fire()

        #expect(fakes.devices.values[m1.id] == RawMouseFakes.systemValue)
        #expect(sut.state.rawMouseStatus == .waitingForGame)
    }
}

// MARK: - Private

private extension AppControllerTests {

    func makeSUT(
        _ fakes: RawMouseFakes,
        settings: InMemorySettingsStore = InMemorySettingsStore(),
        loginItem: FakeLoginItemService = FakeLoginItemService(),
        shell: SpyAppShell = SpyAppShell(),
        rawMouse: RawMouseController? = nil,
    ) -> AppController {
        AppController(environment: AppEnvironment(
            rawMouse: rawMouse ?? RawMouseController(environment: fakes.environment),
            game: fakes.game,
            devices: fakes.devices,
            settings: settings,
            loginItem: loginItem,
            shell: shell,
            info: info,
        ))
    }
}
