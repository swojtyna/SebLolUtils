import Foundation
import SebLolUtilsCore
import Testing

@Suite("Raw mouse: apply and restore")
struct RawMouseControllerApplyTests {

    private let m1 = RawMouseFakes.m1
    private let m2 = RawMouseFakes.m2
    private let system = RawMouseFakes.systemValue

    @Test("1. Game focus saves the original before writing -1")
    func appliesOnGameFocus() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        let record = RecoveryRecord(
            bootSessionID: "boot-1",
            updatedAt: fakes.clock.now,
            devices: [RawMouseFakes.entry(m1, original: system)],
        )

        let calls = fakes.calls { fakes.game.send(.frontmost) }

        #expect(calls == [.save(record), .write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("2. Reconciling twice while holding writes nothing")
    func idempotent() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)

        let calls = fakes.calls {
            fakes.timer.fire()
            fakes.timer.fire()
        }

        #expect(calls.isEmpty)
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("3. Game end restores, clears the record and stops the timer")
    func restoresOnGameEnd() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)

        let calls = fakes.calls { fakes.game.send(.notRunning) }

        #expect(calls == [.write(system, m1.id), .clear])
        #expect(fakes.journal.stored == .none)
        #expect(!fakes.timer.isRunning)
        #expect(sut.status == .waitingForGame)
    }

    @Test("4. Frontmost policy restores in background and re-applies on focus")
    func backgroundPolicy() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)

        let toBackground = fakes.writes { fakes.game.send(.background) }
        let toFront = fakes.writes { fakes.game.send(.frontmost) }

        #expect(toBackground == [.write(system, m1.id)])
        #expect(toFront == [.write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("5. While-running policy keeps holding in background")
    func whileRunningPolicy() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes, policy: .whileRunning)
        fakes.game.send(.frontmost)

        let writes = fakes.writes { fakes.game.send(.background) }

        #expect(writes.isEmpty)
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("6. Toggle off mid-match restores; later game events write nothing")
    func toggleOffMidMatch() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)

        let offWrites = fakes.writes { sut.setEnabled(false) }
        let laterWrites = fakes.writes {
            fakes.game.send(.background)
            fakes.game.send(.frontmost)
        }

        #expect(offWrites == [.write(system, m1.id)])
        #expect(sut.status == .off)
        #expect(laterWrites.isEmpty)
    }

    @Test("7. Toggle on while the game is frontmost holds at once")
    func toggleOnWhileFrontmost() {
        let fakes = RawMouseFakes(game: .frontmost)
        let sut = makeSUT(fakes, enabled: false)

        let writes = fakes.writes { sut.setEnabled(true) }

        #expect(writes == [.write(-1, m1.id)])
    }

    @Test("8. Shutdown restores synchronously and clears the record")
    func shutdownRestores() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)

        let calls = fakes.calls { sut.shutdown() }

        #expect(calls == [.write(system, m1.id), .clear])
        #expect(fakes.journal.stored == .none)
    }

    @Test("The record is cleared only after the device reads its restored value (never clear before restore)")
    func clearsAfterRestore() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)
        var valuesAtClear: [Int32?] = []
        fakes.journal.onClear = { valuesAtClear.append(fakes.devices.acceleration(of: m1.id)) }

        fakes.game.send(.notRunning)

        #expect(valuesAtClear == [system])
        #expect(sut.status == .waitingForGame)
    }

    @Test("9. A device already at -1 is never captured, recorded or restored")
    func neverCapturesRaw() {
        let fakes = RawMouseFakes(mice: [m1: -1])
        let sut = makeSUT(fakes)

        let startCalls = fakes.calls { fakes.game.send(.frontmost) }
        let endCalls = fakes.calls { fakes.game.send(.notRunning) }

        #expect(startCalls.isEmpty)
        #expect(endCalls.isEmpty)
        #expect(sut.status == .waitingForGame)
    }

    @Test("An ignored device stays untouched for the session even if its value changes")
    func ignoredForSession() {
        let fakes = RawMouseFakes(mice: [m1: -1])
        let sut = makeSUT(fakes)
        fakes.game.send(.frontmost)
        fakes.externalWrite(system, to: m1)

        let calls = fakes.calls { fakes.timer.fire() }

        #expect(calls.isEmpty)
        #expect(sut.status == .active(deviceCount: 0))
    }

    @Test("33. No timer while idle; a 2 s timer while holding")
    func noPollingWhenIdle() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)

        let idleRunning = fakes.timer.isRunning
        fakes.game.send(.frontmost)

        #expect(!idleRunning)
        #expect(fakes.timer.interval == 2)
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("34. Only devices with a real value are written and restored")
    func mixedDevices() {
        let fakes = RawMouseFakes(mice: [m1: system, m2: -1])
        let sut = makeSUT(fakes)

        let startWrites = fakes.writes { fakes.game.send(.frontmost) }
        let recorded = fakes.recorded
        let endWrites = fakes.writes { fakes.game.send(.notRunning) }

        #expect(startWrites == [.write(-1, m1.id)])
        #expect(recorded == [RawMouseFakes.entry(m1, original: system)])
        #expect(endWrites == [.write(system, m1.id)])
        #expect(sut.status == .waitingForGame)
    }
}

// MARK: - Helpers

private extension RawMouseControllerApplyTests {

    func makeSUT(
        _ fakes: RawMouseFakes,
        enabled: Bool = true,
        policy: ActivationPolicy = .whileFrontmost,
    ) -> RawMouseController {
        let sut = RawMouseController(environment: fakes.environment, policy: policy)
        fakes.routeGameChanges(to: sut)
        sut.setEnabled(enabled)
        sut.launch()
        return sut
    }
}
