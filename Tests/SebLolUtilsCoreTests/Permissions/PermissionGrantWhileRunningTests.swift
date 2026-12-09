import SebLolUtilsCore
import Testing

/// The user turns a feature on, macOS is asked once, and the grant arrives later in System Settings.
@MainActor
@Suite("Permission granted while the app runs")
struct PermissionGrantWhileRunningTests {

    let service = FakePermissionService()
    let timer = FakeTimer()
    let settings = FakeSettingsStore()
    let feature = FakeFeature(.cursorRestore, permissions: [.accessibility])

    @Test("Polling keeps going after the request and the next tick clears the warning")
    func grantAfterRequest() {
        let sut = makeSUT()
        sut.launch()

        sut.toggle(.cursorRestore)
        timer.fire()
        let waitingAfterRequest = sut.rows.first?.isWaitingForPermission
        service.granted = [.accessibility]
        timer.fire()

        #expect(service.requests == [.accessibility])
        #expect(waitingAfterRequest == true)
        #expect(sut.rows.first?.missingPermissions == [])
        #expect(feature.lastContext?.hasPermissions == true)
    }

    @Test("Granted but needing a relaunch: the feature stays held and the row says so, polling goes on")
    func needsRelaunch() {
        let sut = makeSUT()
        sut.launch()
        sut.toggle(.cursorRestore)
        var changes = 0
        sut.onChange = { changes += 1 }

        service.needsRelaunch = [.accessibility]
        timer.fire()

        #expect(changes == 1)
        #expect(sut.rows.first?.relaunchPermissions == [.accessibility])
        #expect(sut.rows.first?.isWaitingForRelaunch == true)
        #expect(feature.lastContext?.hasPermissions == false)
        #expect(timer.isRunning)
    }

    @Test("A relaunch-pending grant that macOS applies after all starts the feature on the next tick")
    func relaunchPendingThenGranted() {
        let sut = makeSUT()
        sut.launch()
        sut.toggle(.cursorRestore)
        service.needsRelaunch = [.accessibility]
        timer.fire()

        service.granted = [.accessibility]
        timer.fire()

        #expect(sut.rows.first?.missingPermissions == [])
        #expect(sut.rows.first?.relaunchPermissions == [])
        #expect(feature.lastContext?.hasPermissions == true)
    }

    @Test("Still denied 10 s after Allow…: the row carries the stale entry, and the diagnostics the raw answers")
    func staleEntry() {
        let clock = FakeClock()
        let sut = makeSUT(clock: clock)
        sut.launch()
        sut.toggle(.cursorRestore)
        sut.openSettings(for: .accessibility)

        clock.advance(by: PermissionMonitor.staleHintDelay)
        timer.fire()

        #expect(sut.rows.first?.stalePermissions == [.accessibility])
        #expect(sut.diagnostics().first?.hasPrefix("Accessibility: HIDCheckAccess(PostEvent)=denied") == true)
    }

    func makeSUT(clock: FakeClock? = nil) -> FeatureHost {
        FeatureHost(
            features: [feature],
            game: FakeGameMonitor(),
            system: FakeSystemEvents(),
            settings: settings,
            permissions: PermissionMonitor(service: service, timer: timer, clock: clock),
        )
    }
}
