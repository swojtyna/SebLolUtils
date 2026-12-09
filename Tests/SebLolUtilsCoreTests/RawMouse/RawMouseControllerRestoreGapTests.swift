import Foundation
import SebLolUtilsCore
import Testing

/// A device this app wrote -1 to whose held entry was dropped (`.removed`, missed scans) must still be restored when it
/// comes back at -1 (R1 verification probes P1, P2).
@Suite("Raw mouse: restoring devices whose entry was dropped")
struct RawMouseControllerRestoreGapTests {

    private let m1 = RawMouseFakes.m1
    private let m2 = RawMouseFakes.m2
    private let system = RawMouseFakes.systemValue
    private let flapping: Int32 = 45_056

    @Test("P1. Restore pending, then .removed and the same id back at -1: restored")
    func removedWhilePending() {
        let fakes = RawMouseFakes(mice: [m1: system, m2: system])
        let sut = makeHoldingSUT(fakes)
        fakes.externalWrite(nil, to: m1)
        fakes.game.send(.notRunning)
        fakes.devices.devices = [m2]
        fakes.devices.emit(.removed(m1.id))
        fakes.devices.devices = [m1, m2]
        fakes.externalWrite(-1, to: m1)

        fakes.devices.emit(.added(m1))

        #expect(fakes.devices.values[m1.id] == .some(system))
        #expect(fakes.termination.calls.last == true)
        #expect(fakes.journal.stored == .none)
        #expect(sut.status == .waitingForGame)
    }

    @Test("P2. Restore pending, then 3 missed scans and the device back at -1: restored")
    func missedScansWhilePending() {
        let fakes = RawMouseFakes(mice: [m1: system, m2: system])
        let sut = makeHoldingSUT(fakes)
        fakes.externalWrite(nil, to: m1)
        fakes.devices.devices = [m2]
        fakes.game.send(.notRunning)
        fakes.timer.fire()
        fakes.timer.fire()
        fakes.devices.devices = [m1, m2]
        fakes.externalWrite(-1, to: m1)

        fakes.devices.emit(.added(m1))

        #expect(fakes.devices.values[m1.id] == .some(system))
        #expect(fakes.journal.stored == .none)
        #expect(sut.status == .waitingForGame)
    }

    @Test("A device dropped after missed scans stays in the record until it is restored")
    func missedScansKeepRecord() {
        let fakes = RawMouseFakes(mice: [m1: system, m2: system])
        let sut = makeHoldingSUT(fakes)
        fakes.externalWrite(nil, to: m1)
        fakes.devices.devices = [m2]
        fakes.game.send(.notRunning)
        fakes.timer.fire()
        fakes.timer.fire()

        #expect(fakes.recorded == [RawMouseFakes.entry(m1, original: system)])
        #expect(sut.status == .waitingForGame)
    }

    @Test("A dropped device back with a real value is left alone and forgotten")
    func droppedDeviceBackWithValue() {
        let fakes = RawMouseFakes(mice: [m1: system, m2: system])
        let sut = makeHoldingSUT(fakes)
        fakes.externalWrite(nil, to: m1)
        fakes.devices.devices = [m2]
        fakes.game.send(.notRunning)
        fakes.timer.fire()
        fakes.timer.fire()
        fakes.devices.devices = [m1, m2]
        fakes.externalWrite(flapping, to: m1)

        let writes = fakes.writes { fakes.devices.emit(.added(m1)) }

        #expect(writes.isEmpty)
        #expect(fakes.journal.stored == .none)
        #expect(sut.status == .waitingForGame)
    }

    @Test("After a confirmed restore, a later -1 outside a match is the user's and is not touched")
    func restoredDeviceNotClobbered() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        fakes.game.send(.notRunning)
        fakes.externalWrite(-1, to: m1)

        let writes = fakes.writes { fakes.devices.emit(.added(m1)) }

        #expect(writes.isEmpty)
        #expect(sut.status == .waitingForGame)
    }

    @Test("A conflict revert also updates the last written entry, so a re-adopt restores the user's value")
    func conflictRevertUpdatesWritten() {
        let fakes = RawMouseFakes(mice: [m1: system, m2: system])
        let sut = makeHoldingSUT(fakes)
        for _ in 0 ..< 4 {
            fakes.externalWrite(flapping, to: m1)
            fakes.timer.fire()
            fakes.clock.advance(by: 5)
        }
        fakes.devices.devices = [m2]
        (0 ..< 3).forEach { _ in fakes.timer.fire() }
        fakes.devices.devices = [m1, m2]
        fakes.externalWrite(-1, to: m1)
        fakes.timer.fire()

        let writes = fakes.writes { fakes.game.send(.notRunning) }

        #expect(writes.contains(.write(system, m1.id)))
        #expect(!writes.contains(.write(flapping, m1.id)))
        #expect(sut.status == .waitingForGame)
    }
}

// MARK: - Helpers

private extension RawMouseControllerRestoreGapTests {

    func makeHoldingSUT(_ fakes: RawMouseFakes) -> RawMouseController {
        let sut = RawMouseController(environment: fakes.environment)
        fakes.routeGameChanges(to: sut)
        sut.setEnabled(true)
        sut.launch()
        fakes.game.send(.frontmost)
        return sut
    }
}
