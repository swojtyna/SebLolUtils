import SebLolUtilsCore
import Testing

@Suite("Feature host")
struct FeatureHostTests {

    private let match = LeagueState(match: .frontmost, isClientOpen: true)

    @Test("Launch runs every feature's recovery before the first reconcile, with the persisted toggles")
    func launchOrder() {
        let log = FakeFeatureLog()
        let rawMouse = FakeFeature(.rawMouse, log: log)
        let hotCorners = FakeFeature(.hotCorners, log: log)
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .hotCorners)
        let sut = makeSUT([rawMouse, hotCorners], settings: settings)

        sut.launch()
        sut.launch()

        #expect(log.entries == ["rawMouse launch", "hotCorners launch", "rawMouse reconcile", "hotCorners reconcile"])
        #expect(rawMouse.calls.first == .launch(FeatureContext()))
        #expect(hotCorners.lastContext?.isEnabled == true)
    }

    @Test("A game change reconciles every feature before the host reports it")
    func gameChange() {
        let log = FakeFeatureLog()
        let game = FakeGameMonitor()
        let sut = makeSUT([FakeFeature(.rawMouse, log: log), FakeFeature(.cursorLock, log: log)], game: game)
        sut.launch()
        var entriesAtChange: [String] = []
        sut.onChange = { entriesAtChange = log.entries }

        game.send(match)

        #expect(entriesAtChange.suffix(2) == ["rawMouse reconcile", "cursorLock reconcile"])
        #expect(sut.league == match)
    }

    @Test("Sleep and session switches reach every context")
    func systemEvents() {
        let feature = FakeFeature(.rawMouse)
        let system = FakeSystemEvents()
        let sut = makeSUT([feature], system: system)
        sut.launch()

        system.emit(.willSleep)
        let asleep = feature.lastContext
        system.emit(.didWake)
        system.emit(.sessionResigned)
        let away = feature.lastContext
        system.emit(.sessionActivated)

        #expect(asleep?.isSleeping == true)
        #expect(away?.isSleeping == false)
        #expect(away?.isSessionActive == false)
        #expect(feature.lastContext == FeatureContext())
    }

    @Test("Toggling persists the wish and reconciles only that feature")
    func toggle() {
        let rawMouse = FakeFeature(.rawMouse)
        let cursorLock = FakeFeature(.cursorLock)
        let settings = FakeSettingsStore()
        let sut = makeSUT([rawMouse, cursorLock], settings: settings)
        sut.launch()
        let cursorLockCalls = cursorLock.calls.count

        sut.toggle(.rawMouse)

        #expect(settings.isEnabled(.rawMouse))
        #expect(rawMouse.calls.last == .reconcile(FeatureContext(isEnabled: true)))
        #expect(cursorLock.calls.count == cursorLockCalls)
    }

    @Test("A feature that is not registered cannot be toggled")
    func toggleUnregistered() {
        let settings = FakeSettingsStore()
        let sut = makeSUT([FakeFeature(.rawMouse)], settings: settings)
        sut.launch()

        sut.toggle(.shakeToLocate)

        #expect(!settings.isEnabled(.shakeToLocate))
    }

    @Test("Commands go to the named feature only")
    func commands() {
        let rawMouse = FakeFeature(.rawMouse)
        let cursorLock = FakeFeature(.cursorLock)
        let sut = makeSUT([rawMouse, cursorLock])
        sut.launch()

        sut.perform(.retry, on: .cursorLock)

        #expect(cursorLock.calls.last == .perform(.retry))
        #expect(!rawMouse.calls.contains(.perform(.retry)))
    }

    @Test("Shutdown reaches every feature once; later contexts say the app is terminating")
    func shutdown() {
        let log = FakeFeatureLog()
        let game = FakeGameMonitor()
        let rawMouse = FakeFeature(.rawMouse, log: log)
        let sut = makeSUT([rawMouse, FakeFeature(.hotCorners, log: log)], game: game)
        sut.launch()

        sut.shutdown()
        sut.shutdown()
        game.send(match)

        #expect(log.entries.filter { $0.hasSuffix("shutdown") } == ["rawMouse shutdown", "hotCorners shutdown"])
        #expect(rawMouse.lastContext?.isTerminating == true)
    }

    @Test("A feature's own change is reported")
    func featureChange() {
        let feature = FakeFeature(.rawMouse)
        let sut = makeSUT([feature])
        sut.launch()
        var changes = 0
        sut.onChange = { changes += 1 }

        feature.change(to: FeaturePresentation(activity: .active))

        #expect(changes == 1)
    }

    @Test("Rows follow registration order with the wish and each feature's presentation; diagnostics too")
    func rowsAndDiagnostics() {
        let rawMouse = FakeFeature(.rawMouse, title: "Raw Mouse")
        rawMouse.presentation = FeaturePresentation(subtitle: "Active", activity: .active)
        rawMouse.diagnosticLines = ["Raw Mouse: on"]
        let hotCorners = FakeFeature(.hotCorners, title: "Disable Hot Corners")
        hotCorners.diagnosticLines = ["Hot Corners: off"]
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .rawMouse)
        let sut = makeSUT([rawMouse, hotCorners], settings: settings)

        #expect(sut.rows == [
            FeatureRowState(
                descriptor: rawMouse.descriptor,
                isEnabled: true,
                presentation: FeaturePresentation(subtitle: "Active", activity: .active),
            ),
            FeatureRowState(descriptor: hotCorners.descriptor, isEnabled: false),
        ])
        #expect(sut.diagnostics() == ["Raw Mouse: on", "Hot Corners: off"])
    }

    @Test("The activation policy comes from settings")
    func policy() {
        let feature = FakeFeature(.rawMouse)
        let settings = FakeSettingsStore()
        settings.activationPolicy = .whileRunning
        let sut = makeSUT([feature], settings: settings)

        sut.launch()

        #expect(feature.lastContext?.policy == .whileRunning)
        #expect(sut.policy == .whileRunning)
    }
}

// MARK: - Helpers

private extension FeatureHostTests {

    func makeSUT(
        _ features: [FakeFeature],
        game: FakeGameMonitor = FakeGameMonitor(),
        system: FakeSystemEvents = FakeSystemEvents(),
        settings: FakeSettingsStore = FakeSettingsStore(),
        permissions: PermissionMonitor = PermissionMonitor(service: FakePermissionService(), timer: FakeTimer()),
    ) -> FeatureHost {
        FeatureHost(features: features, game: game, system: system, settings: settings, permissions: permissions)
    }
}
