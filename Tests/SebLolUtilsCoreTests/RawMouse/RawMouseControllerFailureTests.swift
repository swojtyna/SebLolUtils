import Foundation
import SebLolUtilsCore
import Testing

@Suite("Raw mouse: failed writes")
struct RawMouseControllerFailureTests {

    private let m1 = RawMouseFakes.m1
    private let m2 = RawMouseFakes.m2
    private let system = RawMouseFakes.systemValue

    @Test("23. Writing -1 fails: entry saved then removed, writeFailed, retried after 2 s")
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
        let earlyWrites = fakes.writes { fakes.timer.fire() }
        fakes.clock.advance(by: 2)
        let retryWrites = fakes.writes { fakes.timer.fire() }

        #expect(calls == [.save(saved), .write(-1, m1.id), .clear])
        #expect(status == .writeFailed)
        #expect(earlyWrites.isEmpty)
        #expect(retryWrites == [.write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("A write reported as failed that still landed keeps the entry and is restored after the match")
    func writeLandsButReportsFailure() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.devices.misreportWrites = [m1.id]

        fakes.game.send(.frontmost)
        let recorded = fakes.recorded
        fakes.devices.misreportWrites = []
        fakes.timer.fire()
        let endWrites = fakes.writes { fakes.game.send(.notRunning) }

        #expect(recorded == [RawMouseFakes.entry(m1, original: system)])
        #expect(endWrites == [.write(system, m1.id)])
        #expect(fakes.journal.stored == .none)
        #expect(sut.status == .waitingForGame)
    }

    @Test("A device this app wrote is never ignored when it reads -1 without an entry")
    func writtenDeviceNeverIgnored() {
        let fakes = RawMouseFakes(mice: [m1: system, m2: system])
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)
        for _ in 0 ..< 3 {
            fakes.devices.devices = [m2]
            fakes.timer.fire()
        }
        fakes.devices.devices = [m1, m2]
        fakes.timer.fire()

        let endWrites = fakes.writes { fakes.game.send(.notRunning) }

        #expect(endWrites.contains(.write(system, m1.id)))
        #expect(sut.status == .waitingForGame)
    }

    @Test("A failing write backs off 2, 4, 8 … up to 60 s and logs once")
    func writeFailureBacksOff() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.devices.failWrites = [m1.id]
        var attempts: [TimeInterval] = []

        fakes.game.send(.frontmost)
        attempts.append(0)
        for second in stride(from: 2, through: 140, by: 2) {
            fakes.clock.advance(by: 2)
            if !fakes.writes(during: { fakes.timer.fire() }).isEmpty {
                attempts.append(TimeInterval(second))
            }
        }

        #expect(attempts == [0, 2, 6, 14, 30, 62, 122])
        #expect(fakes.logger.entries.count == 1)
        #expect(sut.status == .writeFailed)
    }

    @Test("Try Again after a write failure retries at once")
    func retryIgnoresBackoff() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.devices.failWrites = [m1.id]
        fakes.game.send(.frontmost)
        fakes.devices.failWrites = []

        let writes = fakes.writes { sut.retry() }

        #expect(writes == [.write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("A failing save prevents the HID write")
    func saveFailsNoWrite() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.journal.failSaves = true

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
        #expect(fakes.journal.stored == .none)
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
        fakes.routeGameChanges(to: sut)
        sut.setEnabled(true)
        sut.launch()
        return sut
    }
}
