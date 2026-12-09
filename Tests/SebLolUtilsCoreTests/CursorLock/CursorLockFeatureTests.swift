import SebLolUtilsCore
import Testing

@Suite("Cursor Lock: controller")
struct CursorLockFeatureTests {

    private let match = CursorLockFixture.match
    private let clamp = CursorLockFixture.windowClamp

    @Test("Enabled, granted, window present: the match coming to the front locks and starts the poll")
    func locksInMatch() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        sut.launch(FeatureContext(isEnabled: true))

        sut.reconcile(match)

        #expect(ports.tap.isRunning)
        #expect(ports.tap.clamp == clamp)
        #expect(ports.timer.interval == CursorLockFeature.pollInterval)
        #expect(sut.presentation(for: match).activity == .active)
    }

    @Test("⌘⇥ away from the match drops the clamp, stops the tap and the poll")
    func releasesInBackground() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        sut.launch(match)
        var background = match
        background.league = LeagueState(match: .background, isClientOpen: true)

        sut.reconcile(background)

        #expect(ports.tap.clamps == [clamp, nil])
        #expect(!ports.tap.isRunning)
        #expect(!ports.timer.isRunning)
        #expect(sut.status == .waitingForGame)
    }

    @Test("Hidden whileRunning policy: a match in the background still runs no tap and no clamp")
    func backgroundUnderWhileRunning() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        var background = match
        background.policy = .whileRunning
        background.league = LeagueState(match: .background, isClientOpen: true)

        sut.launch(background)

        #expect(!ports.tap.isRunning)
        #expect(ports.tap.clamps.isEmpty)
        #expect(sut.status == .waitingForGame)
    }

    @Test("Off: nothing runs during a match")
    func offDoesNothing() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        var off = match
        off.isEnabled = false

        sut.launch(off)

        #expect(ports.tap.startCount == 0)
        #expect(!ports.timer.isRunning)
        #expect(sut.status == .off)
    }

    @Test("No Input Monitoring: the tap is not started, the explainer shows; the grant locks without relaunch")
    func permission() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        var denied = match
        denied.hasPermissions = false
        sut.launch(denied)
        let waiting = sut.presentation(for: denied)

        sut.reconcile(match)

        #expect(waiting.options.contains(MenuItemModel(.info(title: CursorLockMenuText.permissionExplainer[0]))))
        #expect(ports.tap.startCount == 1)
        #expect(ports.tap.clamp == clamp)
    }

    @Test("Loading screen without a window: looking for it; the next poll finds it and locks")
    func windowAppears() {
        let ports = CursorLockPorts(withWindow: false)
        let sut = makeSUT(ports)
        sut.launch(match)
        let before = sut.status

        ports.windows.entries = [CursorLockFixture.windowEntry]
        ports.timer.fire()

        #expect(before == .noWindow)
        #expect(ports.tap.clamp == clamp)
        #expect(ports.tap.reviveCount == 1)
    }

    @Test("The window missing from one poll keeps the last known bounds; a new game process forgets them")
    func lastKnownWindow() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        sut.launch(match)

        ports.windows.entries = []
        ports.timer.fire()
        let afterMiss = ports.tap.clamp
        ports.windows.pid = 43
        ports.timer.fire()

        #expect(afterMiss == clamp)
        #expect(ports.tap.clamp == nil)
        #expect(sut.status == .noWindow)
    }

    @Test("Edge inset on: the clamp keeps 2 pt off the display's top edge; the option toggles from the menu")
    func edgeInset() {
        let ports = CursorLockPorts()
        ports.windows.entries = [WindowEntry(pid: 42, bounds: CursorLockFixture.displayA.bounds, layer: 1000, alpha: 1)]
        let sut = makeSUT(ports)
        sut.launch(match)
        let plain = ports.tap.clamp

        sut.perform(.toggleOption(CursorLockMenuText.edgeInsetOptionID))

        #expect(plain?.rect.minY == 0)
        #expect(ports.store.isEdgeInsetOn)
        #expect(ports.tap.clamp?.rect.minY == 2)
        #expect(ports.tap.clamp?.rect.maxX == 1917)
    }

    @Test("Window bounds change: the new clamp is pushed and a cursor left outside is pulled in once")
    func windowMoves() {
        let ports = CursorLockPorts()
        ports.cursor.location = ScreenPoint(x: 1300, y: 700)
        let sut = makeSUT(ports)
        sut.launch(match)

        let bounds = ScreenRect(x: 0, y: 0, width: 800, height: 600)
        ports.windows.entries = [WindowEntry(pid: 42, bounds: bounds, layer: 1000, alpha: 1)]
        ports.timer.fire()
        ports.timer.fire()

        #expect(ports.tap.clamp == LockClamp(rect: ScreenRect(x: 1, y: 1, width: 798, height: 598)))
        #expect(ports.cursor.warps == [ScreenPoint(x: 799, y: 599)])
        #expect(ports.tap.clamps.count == 2)
    }

    @Test("A press held outside the window at activation defers the lock until the button goes up")
    func deferredEngage() {
        let ports = CursorLockPorts()
        ports.cursor.location = ScreenPoint(x: 500, y: 90)
        ports.cursor.isLeftButtonDown = true
        let sut = makeSUT(ports)
        sut.launch(match)
        let deferred = sut.status

        ports.cursor.isLeftButtonDown = false
        ports.tap.send(.leftMouseUp)

        #expect(deferred == .deferred)
        #expect(ports.tap.clamps == [clamp])
    }

    @Test("Sleep releases; waking with the match still in front locks again")
    func sleepAndWake() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        sut.launch(match)
        var asleep = match
        asleep.isSleeping = true

        sut.reconcile(asleep)
        let whileAsleep = ports.tap.clamp
        sut.reconcile(match)

        #expect(whileAsleep == nil)
        #expect(ports.tap.clamp == clamp)
    }

    @Test("macOS refuses the tap: failed with a Try Again row; a later poll that succeeds locks")
    func tapFailure() {
        let ports = CursorLockPorts()
        ports.tap.refusesStart = true
        let sut = makeSUT(ports)
        sut.launch(match)
        ports.timer.fire()
        let failed = sut.presentation(for: match)

        ports.tap.refusesStart = false
        ports.timer.fire()

        #expect(failed.warnings.count == 1)
        #expect(failed.activity == .attention)
        #expect(ports.log.entries.count == 1)
        #expect(ports.tap.clamp == clamp)
    }

    @Test("A tap disabled by macOS is revived and stays locked")
    func tapDisabled() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        sut.launch(match)

        ports.tap.send(.disabled)

        #expect(ports.tap.reviveCount == 1)
        #expect(ports.tap.clamps == [clamp])
    }

    @Test("Quit stops the tap and drops the clamp; nothing is left to restore")
    func shutdown() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        sut.launch(match)

        sut.shutdown()

        #expect(ports.tap.clamps == [clamp, nil])
        #expect(!ports.tap.isRunning)
        #expect(!ports.timer.isRunning)
    }

    @Test("Reconciling twice with the same context pushes the clamp once")
    func idempotent() {
        let ports = CursorLockPorts()
        let sut = makeSUT(ports)
        sut.launch(match)

        sut.reconcile(match)
        sut.reconcile(match)

        #expect(ports.tap.clamps.count == 1)
        #expect(ports.tap.startCount == 1)
    }
}

// MARK: - Helpers

extension CursorLockFeatureTests {

    func makeSUT(_ ports: CursorLockPorts) -> CursorLockFeature {
        CursorLockFeature(environment: ports.environment)
    }
}
