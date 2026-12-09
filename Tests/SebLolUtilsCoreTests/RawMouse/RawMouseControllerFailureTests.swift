import Foundation
import SebLolUtilsCore
import Testing

@Suite("Raw mouse: failed writes")
struct RawMouseControllerFailureTests {

    private let m1 = RawMouseFakes.m1
    private let system = RawMouseFakes.systemValue

    @Test("23. Writing -1 fails: entry saved then removed, writeFailed, next tick retries")
    func writeFails() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.devices.failWrites = [m1.id]
        let saved = RecoveryRecord(
            bootSessionID: "boot-1",
            updatedAt: fakes.clock.now,
            devices: [RawMouseFakes.entry(m1, original: system)],
        )

        let calls = fakes.calls { fakes.game.send(.frontmost) }
        let status = sut.status
        fakes.devices.failWrites = []
        let retryWrites = fakes.writes { fakes.timer.fire() }

        #expect(calls == [.save(saved), .write(-1, m1.id), .clear])
        #expect(status == .writeFailed)
        #expect(retryWrites == [.write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("A failing save prevents the HID write")
    func saveFailsNoWrite() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.store.failSaves = true

        let writes = fakes.writes { fakes.game.send(.frontmost) }

        #expect(writes.isEmpty)
        #expect(sut.status == .writeFailed)
    }

    @Test("24. Restore fails: pending, record kept, timer on; next good tick clears and stops")
    func restoreFailsThenSucceeds() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)
        fakes.devices.failWrites = [m1.id]

        fakes.game.send(.notRunning)
        let status = sut.status
        let recorded = fakes.recorded
        let timerRunning = fakes.timer.isRunning
        fakes.devices.failWrites = []
        let retryWrites = fakes.writes { fakes.timer.fire() }

        #expect(status == .restorePending)
        #expect(recorded == [RawMouseFakes.entry(m1, original: system)])
        #expect(timerRunning)
        #expect(retryWrites == [.write(system, m1.id)])
        #expect(fakes.store.stored == .none)
        #expect(!fakes.timer.isRunning)
        #expect(sut.status == .waitingForGame)
    }

    @Test("25. Restore fails at quit: the record stays for the next launch")
    func restoreFailsAtQuit() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)
        fakes.devices.failWrites = [m1.id]

        sut.shutdown()

        #expect(fakes.recorded == [RawMouseFakes.entry(m1, original: system)])
        #expect(sut.status == .restorePending)
    }

    @Test("Restore Now retries a pending restore")
    func restoreNowRetriesPending() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)
        fakes.devices.failWrites = [m1.id]
        fakes.game.send(.notRunning)
        fakes.devices.failWrites = []

        let writes = fakes.writes { sut.restoreNow() }

        #expect(writes == [.write(system, m1.id)])
        #expect(sut.status == .waitingForGame)
    }
}

// MARK: - Helpers

private extension RawMouseControllerFailureTests {

    func makeSUT(_ fakes: RawMouseFakes) -> RawMouseController {
        let sut = RawMouseController(environment: fakes.environment)
        sut.setEnabled(true)
        sut.launch()
        return sut
    }
}
