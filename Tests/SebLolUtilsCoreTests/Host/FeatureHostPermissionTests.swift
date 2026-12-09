import SebLolUtilsCore
import Testing

@Suite("Feature host: permissions")
struct FeatureHostPermissionTests {

    @Test("An enabled feature without its permission is held back, the row lists it and the host polls")
    func waitsForPermission() {
        let feature = FakeFeature(.cursorLock, permissions: [.accessibility])
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .cursorLock)
        let timer = FakeTimer()
        let sut = makeSUT([feature], settings: settings, permissions: monitor(FakePermissionService(), timer))

        sut.launch()

        #expect(feature.lastContext?.hasPermissions == false)
        #expect(sut.rows.first?.missingPermissions == [.accessibility])
        #expect(sut.rows.first?.isWaitingForPermission == true)
        #expect(timer.isRunning)
    }

    @Test("A grant found by the poll starts the feature, stops polling and is reported")
    func grantStartsFeature() {
        let feature = FakeFeature(.cursorLock, permissions: [.inputMonitoring])
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .cursorLock)
        let service = FakePermissionService()
        let timer = FakeTimer()
        let sut = makeSUT([feature], settings: settings, permissions: monitor(service, timer))
        sut.launch()
        var changes = 0
        sut.onChange = { changes += 1 }

        service.granted = [.inputMonitoring]
        timer.fire()

        #expect(feature.lastContext?.hasPermissions == true)
        #expect(sut.rows.first?.missingPermissions == [])
        #expect(!timer.isRunning)
        #expect(changes == 1)
    }

    @Test("Turning a feature on asks for its permission once per launch; turning it off stops polling")
    func requestOnEnable() {
        let feature = FakeFeature(.cursorLock, permissions: [.accessibility])
        let service = FakePermissionService()
        let timer = FakeTimer()
        let sut = makeSUT([feature], permissions: monitor(service, timer))
        sut.launch()
        let pollingWhileOff = timer.isRunning

        sut.toggle(.cursorLock)
        let pollingWhileOn = timer.isRunning
        sut.toggle(.cursorLock)
        sut.toggle(.cursorLock)
        sut.toggle(.cursorLock)

        #expect(service.requests == [.accessibility])
        #expect(!pollingWhileOff)
        #expect(pollingWhileOn)
        #expect(!timer.isRunning)
    }

    @Test("Features without permissions never read, request or poll")
    func noPermissionsNoTCC() {
        let service = FakePermissionService()
        let timer = FakeTimer()
        let settings = FakeSettingsStore()
        let sut = makeSUT([FakeFeature(.rawMouse)], settings: settings, permissions: monitor(service, timer))
        sut.launch()

        sut.toggle(.rawMouse)
        sut.refreshPermissions()

        #expect(service.statusReads.isEmpty)
        #expect(service.requests.isEmpty)
        #expect(!timer.isRunning)
    }

    @Test("A revoked permission, found on menu open or wake, releases the feature")
    func revocation() {
        let feature = FakeFeature(.cursorLock, permissions: [.accessibility])
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .cursorLock)
        let service = FakePermissionService(granted: [.accessibility])
        let system = FakeSystemEvents()
        let sut = makeSUT([feature], system: system, settings: settings, permissions: monitor(service, FakeTimer()))
        sut.launch()

        service.granted = []
        sut.refreshPermissions()
        let afterMenuOpen = feature.lastContext?.hasPermissions
        service.granted = [.accessibility]
        system.emit(.didWake)

        #expect(afterMenuOpen == false)
        #expect(feature.lastContext?.hasPermissions == true)
    }

    @Test("While a feature with a permission is active the host polls; a revocation stops it and shows the warning")
    func revocationWhileActive() {
        let feature = FakeFeature(.cursorLock, permissions: [.inputMonitoring])
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .cursorLock)
        let service = FakePermissionService(granted: [.inputMonitoring])
        let timer = FakeTimer()
        let game = FakeGameMonitor(state: .frontmost)
        let sut = makeSUT([feature], game: game, settings: settings, permissions: monitor(service, timer))
        sut.launch()
        let activeAtStart = feature.lastContext?.isDesired
        let pollingWhileActive = timer.isRunning

        service.granted = []
        timer.fire()

        #expect(activeAtStart == true)
        #expect(pollingWhileActive)
        #expect(feature.lastContext?.isDesired == false)
        #expect(feature.lastContext?.hasPermissions == false)
        #expect(sut.rows.first?.missingPermissions == [.inputMonitoring])
        #expect(timer.isRunning)
    }

    @Test("A granted feature that is not active (no match) does not poll; the match starting begins polling")
    func pollsOnlyWhileActive() {
        let feature = FakeFeature(.cursorLock, permissions: [.accessibility])
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .cursorLock)
        let timer = FakeTimer()
        let game = FakeGameMonitor()
        let service = FakePermissionService(granted: [.accessibility])
        let sut = makeSUT([feature], game: game, settings: settings, permissions: monitor(service, timer))
        sut.launch()
        let pollingWithoutMatch = timer.isRunning

        game.send(.frontmost)
        let pollingInMatch = timer.isRunning
        game.send(.notRunning)

        #expect(!pollingWithoutMatch)
        #expect(pollingInMatch)
        #expect(!timer.isRunning)
    }

    @Test("Open Settings goes to the permission service; shutdown stops polling")
    func openSettingsAndShutdown() {
        let feature = FakeFeature(.cursorLock, permissions: [.accessibility])
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .cursorLock)
        let service = FakePermissionService()
        let timer = FakeTimer()
        let sut = makeSUT(
            [feature],
            game: FakeGameMonitor(state: .frontmost),
            settings: settings,
            permissions: monitor(service, timer),
        )
        sut.launch()
        service.granted = [.accessibility]
        sut.refreshPermissions()

        sut.openSettings(for: .accessibility)
        sut.shutdown()

        #expect(service.openedSettings == [.accessibility])
        #expect(!timer.isRunning)
    }
}

// MARK: - Helpers

private extension FeatureHostPermissionTests {

    func monitor(_ service: FakePermissionService, _ timer: FakeTimer) -> PermissionMonitor {
        PermissionMonitor(service: service, timer: timer)
    }

    func makeSUT(
        _ features: [FakeFeature],
        game: FakeGameMonitor = FakeGameMonitor(),
        system: FakeSystemEvents = FakeSystemEvents(),
        settings: FakeSettingsStore = FakeSettingsStore(),
        permissions: PermissionMonitor,
    ) -> FeatureHost {
        FeatureHost(
            features: features,
            game: game,
            system: system,
            settings: settings,
            permissions: permissions,
        )
    }
}
