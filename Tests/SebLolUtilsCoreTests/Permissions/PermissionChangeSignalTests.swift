import SebLolUtilsCore
import Testing

/// tccd posts a notification after every privacy change: the monitor reads live at once instead of waiting for a poll.
@MainActor
@Suite("Permission monitor: change signals")
struct PermissionChangeSignalTests {

    @Test("A signal reads live and reports a revocation without a poll tick")
    func signalReadsLive() {
        let service = FakePermissionService(granted: [.accessibility])
        let signal = FakePermissionChangeSignal()
        let sut = PermissionMonitor(service: service, timer: FakeTimer(), signals: [signal])
        var changes = 0
        sut.onChange = { changes += 1 }
        sut.track([.accessibility])

        service.granted = []
        signal.fire()
        signal.fire()

        #expect(sut.granted.isEmpty)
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
        #expect(service.liveReads == 0)
    }
}
