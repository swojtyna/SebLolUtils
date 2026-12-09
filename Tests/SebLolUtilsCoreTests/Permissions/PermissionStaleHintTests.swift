import SebLolUtilsCore
import Testing

/// System Settings shows the app on, but macOS ties the entry to an older build's signature: still denied a while
/// after the user went to Settings, the monitor offers remove-and-add.
@MainActor
@Suite("Permission monitor: stale-entry hint")
struct PermissionStaleHintTests {

    let service = FakePermissionService()
    let timer = FakeTimer()
    let clock = FakeClock()

    @Test("Still denied 10 s after Open Settings: the next tick shows the hint and reports it")
    func hintAfterDelay() {
        let sut = makeSUT()
        var changes = 0
        sut.onChange = { changes += 1 }
        sut.openSettings(.accessibility)

        clock.advance(by: PermissionMonitor.staleHintDelay - 1)
        timer.fire()
        let early = sut.staleHints
        clock.advance(by: 1)
        timer.fire()

        #expect(early.isEmpty)
        #expect(sut.staleHints == [.accessibility])
        #expect(changes == 1)
    }

    @Test("Never sent to Settings: no hint, however long it stays denied")
    func noVisitNoHint() {
        let sut = makeSUT()

        clock.advance(by: 600)
        timer.fire()

        #expect(sut.staleHints.isEmpty)
    }

    @Test("The system prompt counts as a visit to Settings")
    func requestCounts() {
        let sut = makeSUT()
        sut.request([.inputMonitoring])

        clock.advance(by: PermissionMonitor.staleHintDelay)
        timer.fire()

        #expect(sut.staleHints == [.inputMonitoring])
    }

    @Test("Going to Settings again hides the hint and restarts the delay")
    func revisitRestarts() {
        let sut = makeSUT()
        sut.openSettings(.accessibility)
        clock.advance(by: PermissionMonitor.staleHintDelay)
        timer.fire()

        sut.openSettings(.accessibility)
        timer.fire()

        #expect(sut.staleHints.isEmpty)
    }

    @Test("A grant clears the hint; a later revocation does not bring it back by itself")
    func grantClears() {
        let sut = makeSUT()
        sut.openSettings(.accessibility)
        clock.advance(by: PermissionMonitor.staleHintDelay)
        timer.fire()

        service.granted = [.accessibility]
        timer.fire()
        let afterGrant = sut.staleHints
        service.granted = []
        sut.refresh()

        #expect(afterGrant.isEmpty)
        #expect(sut.staleHints.isEmpty)
    }

    @Test("Needs a relaunch is not a stale entry")
    func relaunchIsNotStale() {
        let sut = makeSUT()
        sut.openSettings(.accessibility)
        service.needsRelaunch = [.accessibility]

        clock.advance(by: PermissionMonitor.staleHintDelay)
        timer.fire()

        #expect(sut.staleHints.isEmpty)
        #expect(sut.needsRelaunch == [.accessibility])
    }

    @Test("Diagnostics show the raw answers and how long ago Settings was opened")
    func diagnostics() {
        let sut = makeSUT()
        sut.openSettings(.accessibility)
        clock.advance(by: 12)
        timer.fire()

        let lines = sut.diagnostics()

        #expect(lines == [
            "Accessibility: HIDCheckAccess(PostEvent)=denied, AXIsProcessTrusted=false, "
                + "CGPreflightPostEventAccess=false -> denied; Settings opened 12 s ago, remove-and-add hint shown",
            "Input Monitoring: HIDCheckAccess(ListenEvent)=denied, CGPreflightListenEventAccess=false -> denied",
        ])
    }

    func makeSUT() -> PermissionMonitor {
        let sut = PermissionMonitor(service: service, timer: timer, clock: clock)
        sut.track([.accessibility, .inputMonitoring])
        sut.wait(for: [.accessibility, .inputMonitoring])
        return sut
    }
}
