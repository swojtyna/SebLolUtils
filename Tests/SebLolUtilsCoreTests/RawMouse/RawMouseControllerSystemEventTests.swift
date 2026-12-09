import Foundation
import SebLolUtilsCore
import Testing

@Suite("Raw mouse: power and session events")
struct RawMouseControllerSystemEventTests {

    private let m1 = RawMouseFakes.m1
    private let system = RawMouseFakes.systemValue

    @Test("29. Sleep restores; wake with the game frontmost holds again")
    func sleepAndWake() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)

        let sleepWrites = fakes.writes { fakes.system.emit(.willSleep) }
        let wakeWrites = fakes.writes { fakes.system.emit(.didWake) }

        #expect(sleepWrites == [.write(system, m1.id)])
        #expect(wakeWrites == [.write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("31. Session resign restores; session activation holds again")
    func sessionResignAndActivate() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)

        let resignWrites = fakes.writes { fakes.system.emit(.sessionResigned) }
        let resignStatus = sut.status
        let activateWrites = fakes.writes { fakes.system.emit(.sessionActivated) }

        #expect(resignWrites == [.write(system, m1.id)])
        #expect(resignStatus == .waitingForGame)
        #expect(activateWrites == [.write(-1, m1.id)])
    }

    @Test("Sudden and automatic termination are off exactly while devices are held")
    func terminationGuard() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        let whileHolding = fakes.termination.calls
        fakes.devices.failWrites = [m1.id]
        fakes.game.send(.notRunning)
        let whilePending = fakes.termination.calls
        fakes.devices.failWrites = []

        fakes.timer.fire()

        #expect(whileHolding == [false])
        #expect(whilePending == [false])
        #expect(fakes.termination.calls == [false, true])
        #expect(sut.status == .waitingForGame)
    }

    @Test("Status changes are reported through onChange")
    func reportsChanges() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        var changes = 0
        sut.onChange = { changes += 1 }

        fakes.system.emit(.willSleep)
        fakes.timer.fire()

        #expect(changes == 1)
    }
}

// MARK: - Helpers

private extension RawMouseControllerSystemEventTests {

    func makeHoldingSUT(_ fakes: RawMouseFakes) -> RawMouseController {
        let sut = RawMouseController(environment: fakes.environment)
        fakes.routeGameChanges(to: sut)
        sut.setEnabled(true)
        sut.launch()
        fakes.game.send(.frontmost)
        return sut
    }
}
