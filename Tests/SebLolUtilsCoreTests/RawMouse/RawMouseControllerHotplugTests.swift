import Foundation
import SebLolUtilsCore
import Testing

@Suite("Raw mouse: devices coming and going")
struct RawMouseControllerHotplugTests {

    private let m1 = RawMouseFakes.m1
    private let m2 = RawMouseFakes.m2
    private let system = RawMouseFakes.systemValue

    @Test("16. A mouse plugged in mid-match is saved, then set to -1")
    func hotplugAdd() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        let record = RecoveryRecord(
            bootSessionID: "boot-1",
            updatedAt: fakes.clock.now,
            devices: [RawMouseFakes.entry(m1, original: system), RawMouseFakes.entry(m2, original: system)],
        )

        let calls = fakes.calls { fakes.plug(m2, value: system) }

        #expect(calls == [.save(record), .write(-1, m2.id)])
        #expect(sut.status == .active(deviceCount: 2))
    }

    @Test("17. A mouse unplugged mid-match leaves the record and is never written")
    func hotplugRemove() {
        let fakes = RawMouseFakes(mice: [m1: system, m2: system])
        let sut = makeHoldingSUT(fakes)

        let removeWrites = fakes.writes { fakes.unplug(m2) }
        let recorded = fakes.recorded
        let endWrites = fakes.writes { fakes.game.send(.notRunning) }

        #expect(removeWrites.isEmpty)
        #expect(recorded == [RawMouseFakes.entry(m1, original: system)])
        #expect(endWrites == [.write(system, m1.id)])
        #expect(sut.status == .waitingForGame)
    }

    @Test("18. A replugged mouse (new id) is captured from its fresh value")
    func replug() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        let replugged = PointerDevice(id: PointerDeviceID(registryID: 3), name: "Mouse 1")

        let writes = fakes.writes {
            fakes.unplug(m1)
            fakes.plug(replugged, value: system)
        }

        #expect(writes == [.write(-1, replugged.id)])
        #expect(fakes.recorded == [RawMouseFakes.entry(replugged, original: system)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("30. Unreadable after wake: no write, entry kept; adopted once readable")
    func unreadableAfterWake() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        fakes.externalWrite(nil, to: m1)

        let unreadableWrites = fakes.writes { fakes.timer.fire() }
        let recorded = fakes.recorded
        fakes.externalWrite(system, to: m1)
        let readableWrites = fakes.writes { fakes.timer.fire() }

        #expect(unreadableWrites.isEmpty)
        #expect(recorded == [RawMouseFakes.entry(m1, original: system)])
        #expect(readableWrites == [.write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("Unreadable but present at release: kept as pending, restored once readable")
    func unreadableAtRelease() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        fakes.externalWrite(nil, to: m1)

        let unreadableWrites = fakes.writes { fakes.game.send(.notRunning) }
        let status = sut.status
        fakes.externalWrite(-1, to: m1)
        let readableWrites = fakes.writes { fakes.timer.fire() }

        #expect(unreadableWrites.isEmpty)
        #expect(status == .restorePending)
        #expect(readableWrites == [.write(system, m1.id)])
        #expect(sut.status == .waitingForGame)
    }
}

// MARK: - Helpers

private extension RawMouseControllerHotplugTests {

    func makeHoldingSUT(_ fakes: RawMouseFakes) -> RawMouseController {
        let sut = RawMouseController(environment: fakes.environment)
        sut.setEnabled(true)
        sut.launch()
        fakes.game.send(.frontmost)
        return sut
    }
}
