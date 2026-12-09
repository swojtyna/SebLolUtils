import SebLolUtilsCore
import Testing

/// The user turns a feature on, macOS is asked once, and the grant arrives later in System Settings. This process
/// keeps its launch answer, so the grant shows as needing a relaunch (the app controller then relaunches).
@MainActor
@Suite("Permission granted while the app runs")
struct PermissionGrantWhileRunningTests {

    let service = FakePermissionService()
    let timer = FakeTimer()
    let settings = FakeSettingsStore()
    let feature = FakeFeature(.cursorRestore, permissions: [.accessibility])

    @Test("Polling keeps going after the request; the grant holds the feature and the row offers the relaunch")
    func grantAfterRequest() {
        let sut = makeSUT()
        sut.launch()
        sut.toggle(.cursorRestore)
        timer.fire()
        let waitingAfterRequest = sut.rows.first?.isWaitingForPermission
        var changes = 0
        sut.onChange = { changes += 1 }

        service.granted = [.accessibility]
        timer.fire()

        #expect(service.openedSettings == [.accessibility])
        #expect(waitingAfterRequest == true)
        #expect(changes == 1)
        #expect(sut.rows.first?.relaunchPermissions == [.accessibility])
        #expect(sut.rows.first?.isWaitingForRelaunch == true)
        #expect(feature.lastContext?.hasPermissions == false)
        #expect(!timer.isRunning)
    }

    @Test("Granted already at launch: the feature starts without any live read")
    func grantedAtLaunch() {
        service.granted = [.accessibility]
        service.grantedAtLaunch = [.accessibility]
        settings.setEnabled(true, for: .cursorRestore)
        let sut = makeSUT()

        sut.launch()

        #expect(feature.lastContext?.hasPermissions == true)
        #expect(service.liveReads == 0)
        #expect(!timer.isRunning)
    }

    @Test("Diagnostics carry the launch and live answers")
    func diagnostics() {
        let sut = makeSUT()
        sut.launch()

        #expect(sut.diagnostics().first?.hasPrefix("Accessibility: at launch AXIsProcessTrusted=false") == true)
    }

    func makeSUT() -> FeatureHost {
        FeatureHost(
            features: [feature],
            game: FakeGameMonitor(),
            system: FakeSystemEvents(),
            settings: settings,
            permissions: PermissionMonitor(service: service, timer: timer),
        )
    }
}
