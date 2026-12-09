import SebLolUtilsCore
import Testing

@Suite("Permission monitor")
struct PermissionMonitorTests {

    @Test("Only tracked permissions are ever read")
    func readsTrackedOnly() {
        let service = FakePermissionService(granted: [.accessibility])
        let sut = makeSUT(service)

        sut.track([.accessibility])

        #expect(service.statusReads == [.accessibility])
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

        #expect(service.statusReads.isEmpty)
        #expect(service.requests.isEmpty)
        #expect(!timer.isRunning)
    }

    @Test("Polls every second only while a needed permission is missing; a grant stops it and reports")
    func pollsWhileWaiting() {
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
        #expect(changesBeforeGrant == 0)
        #expect(changes == 1)
        #expect(sut.granted == [.inputMonitoring])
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

    @Test("Asks for a missing permission once per launch, never for a granted one")
    func requestsOnce() {
        let service = FakePermissionService(granted: [.inputMonitoring])
        let sut = makeSUT(service)
        sut.track([.accessibility, .inputMonitoring])

        sut.request([.accessibility, .inputMonitoring])
        sut.request([.accessibility])

        #expect(service.requests == [.accessibility])
    }

    @Test("Refresh reports a revoked permission")
    func revocation() {
        let service = FakePermissionService(granted: [.accessibility])
        let sut = makeSUT(service)
        sut.track([.accessibility])
        service.granted = []

        let changed = sut.refresh()
        let unchanged = sut.refresh()

        #expect(changed)
        #expect(!unchanged)
        #expect(sut.granted.isEmpty)
    }

    @Test("Polls while a granted permission is in use, reports its revocation, and stops when no longer in use")
    func watchesPermissionsInUse() {
        let service = FakePermissionService(granted: [.accessibility])
        let timer = FakeTimer()
        let sut = makeSUT(service, timer: timer)
        var changes = 0
        sut.onChange = { changes += 1 }
        sut.track([.accessibility])

        sut.watch([.accessibility])
        let pollingWhileInUse = timer.isRunning
        timer.fire()
        let changesWhileGranted = changes
        service.granted = []
        timer.fire()
        sut.watch([])

        #expect(pollingWhileInUse)
        #expect(changesWhileGranted == 0)
        #expect(changes == 1)
        #expect(sut.granted.isEmpty)
        #expect(!timer.isRunning)
    }

    @Test("Untracked permissions in use are never polled")
    func watchIgnoresUntracked() {
        let timer = FakeTimer()
        let sut = makeSUT(FakePermissionService(), timer: timer)
        sut.track([])

        sut.watch([.inputMonitoring])

        #expect(!timer.isRunning)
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
