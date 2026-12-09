import SebLolUtilsCore
import Testing

/// macOS posts a notification when the Accessibility list changes: the monitor re-reads at once instead of waiting
/// for the next poll.
@MainActor
@Suite("Permission monitor: change signals")
struct PermissionChangeSignalTests {

    @Test("A signal re-reads and reports a grant without a poll tick")
    func signalReReads() {
        let service = FakePermissionService()
        let signal = FakePermissionChangeSignal()
        let sut = PermissionMonitor(service: service, timer: FakeTimer(), signals: [signal])
        var changes = 0
        sut.onChange = { changes += 1 }
        sut.track([.accessibility])

        service.granted = [.accessibility]
        signal.fire()
        signal.fire()

        #expect(sut.granted == [.accessibility])
        #expect(changes == 1)
    }

    @Test("A signal while nothing is tracked reads nothing")
    func untrackedSignal() {
        let service = FakePermissionService()
        let signal = FakePermissionChangeSignal()
        let sut = PermissionMonitor(service: service, timer: FakeTimer(), signals: [signal])
        sut.track([])

        signal.fire()

        #expect(service.statusReads.isEmpty)
    }
}
