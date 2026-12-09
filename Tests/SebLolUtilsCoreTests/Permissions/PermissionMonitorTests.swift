import SebLolUtilsCore
import Testing

@MainActor
@Suite("Permission monitor")
struct PermissionMonitorTests {

    @Test("Only tracked permissions are read, in process once at launch")
    func readsTrackedOnly() {
        let service = FakePermissionService(granted: [.accessibility])
        let sut = makeSUT(service)

        sut.track([.accessibility])

        #expect(service.statusReads == [.accessibility])
        #expect(service.liveReads == 0)
        #expect(sut.granted == [.accessibility])
    }

    @Test("Nothing tracked: no reads, no polling, no prompts")
    func nothingTracked() {
        let service = FakePermissionService()
        let timer = FakeTimer()
        let sut = makeSUT(service, timer: timer)

        sut.track([])
        sut.wait(for: [.accessibility])
        sut.request([.accessibility])
        sut.refresh()

        #expect(service.statusReads.isEmpty)
        #expect(service.liveReads == 0)
        #expect(service.requests.isEmpty)
        #expect(!timer.isRunning)
    }

    @Test("Polls live every second while a needed permission is denied; a grant after launch needs a relaunch")
    func grantWhileRunningNeedsRelaunch() {
        let service = FakePermissionService()
        let timer = FakeTimer()
        let sut = makeSUT(service, timer: timer)
        var changes = 0
        sut.onChange = { changes += 1 }
        sut.track([.inputMonitoring])

        sut.wait(for: [.inputMonitoring])
        let interval = timer.interval
        timer.fire()
        let changesBeforeGrant = changes
        service.granted = [.inputMonitoring]
        timer.fire()

        #expect(interval == 1)
        #expect(service.liveReads == 2)
        #expect(changesBeforeGrant == 0)
        #expect(changes == 1)
        #expect(sut.granted.isEmpty)
        #expect(sut.needsRelaunch == [.inputMonitoring])
        #expect(!timer.isRunning)
    }

    @Test("Nothing needed: no polling")
    func noPollingWhenNotNeeded() {
        let timer = FakeTimer()
        let sut = makeSUT(FakePermissionService(), timer: timer)
        sut.track([.accessibility])

        sut.wait(for: [])

        #expect(!timer.isRunning)
    }

    @Test("Asks once per launch: the prompt while there is no entry, System Settings otherwise; never when granted")
    func requestsOnce() {
        let service = FakePermissionService(granted: [.inputMonitoring])
        service.noEntry = [.accessibility]
        let sut = makeSUT(service)
        sut.track([.accessibility, .inputMonitoring])

        sut.request([.accessibility, .inputMonitoring])
        sut.request([.accessibility])

        #expect(service.requests == [.accessibility])
        #expect(service.openedSettings.isEmpty)
    }

    @Test("An entry that is switched off (or left from an older build) opens System Settings: no prompt would show")
    func requestWithEntryOpensSettings() {
        let service = FakePermissionService()
        let sut = makeSUT(service)
        sut.track([.inputMonitoring])

        sut.request([.inputMonitoring])

        #expect(service.requests.isEmpty)
        #expect(service.openedSettings == [.inputMonitoring])
    }

    @Test("A live read reports a revocation, and a grant again before any relaunch is usable at once")
    func revocation() {
        let service = FakePermissionService(granted: [.accessibility])
        let sut = makeSUT(service)
        var changes = 0
        sut.onChange = { changes += 1 }
        sut.track([.accessibility])

        service.granted = []
        sut.refresh()
        let afterRevocation = sut.granted
        sut.refresh()
        service.granted = [.accessibility]
        sut.refresh()

        #expect(afterRevocation.isEmpty)
        #expect(changes == 2)
        #expect(sut.granted == [.accessibility])
    }

    @Test("Reads asked for while one runs share one more read")
    func coalescesReads() {
        let service = FakePermissionService()
        service.holdsLiveReads = true
        let sut = makeSUT(service)
        sut.track([.accessibility])

        sut.refresh()
        sut.refresh()
        sut.refresh()
        service.answerLiveReads()
        service.answerLiveReads()

        #expect(service.liveReads == 2)
    }

    @Test("A failed live read (no probes) keeps the last answer")
    func failedReadKeepsState() {
        let service = FakePermissionService(granted: [.accessibility])
        service.holdsLiveReads = true
        let sut = makeSUT(service)
        sut.track([.accessibility])

        sut.refresh()
        service.granted = []
        service.answerLiveReadsWithNothing()

        #expect(sut.granted == [.accessibility])
    }

    @Test("Diagnostics show the launch answers, the live answers and the verdict")
    func diagnostics() {
        let service = FakePermissionService()
        let sut = makeSUT(service)
        sut.track([.accessibility])
        service.granted = [.accessibility]
        sut.refresh()

        #expect(sut.diagnostics() == [
            "Accessibility: at launch AXIsProcessTrusted=false, HIDCheckAccess(PostEvent)=denied; "
                + "now AXIsProcessTrusted=true, HIDCheckAccess(PostEvent)=granted -> needs relaunch",
        ])
    }

    @Test("Open Settings goes to the service")
    func openSettings() {
        let service = FakePermissionService()
        let sut = makeSUT(service)

        sut.openSettings(.inputMonitoring)

        #expect(service.openedSettings == [.inputMonitoring])
    }
}

// MARK: - Helpers

private extension PermissionMonitorTests {

    func makeSUT(_ service: FakePermissionService, timer: FakeTimer = FakeTimer()) -> PermissionMonitor {
        PermissionMonitor(service: service, timer: timer)
    }
}
