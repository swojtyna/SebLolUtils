import Foundation
import SebLolUtilsCore
import Testing

@Suite("Raw mouse: values changed by others")
struct RawMouseControllerAdoptionTests {

    private let m1 = RawMouseFakes.m1
    private let system = RawMouseFakes.systemValue
    private let slider: Int32 = 131_072

    @Test("19. Slider moved mid-match: new value adopted on a tick and restored at the end")
    func sliderSeenOnTick() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        fakes.devices.system = slider
        fakes.externalWrite(slider, to: m1)

        let tickWrites = fakes.writes { fakes.timer.fire() }
        let recorded = fakes.recorded
        let endWrites = fakes.writes { fakes.game.send(.notRunning) }

        #expect(tickWrites == [.write(-1, m1.id)])
        #expect(recorded == [RawMouseFakes.entry(m1, original: slider, global: slider)])
        #expect(endWrites == [.write(slider, m1.id)])
        #expect(sut.status == .waitingForGame)
    }

    @Test("20. Slider moved but never observed: restore follows the current system value")
    func sliderNeverObserved() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        fakes.devices.system = slider

        let writes = fakes.writes { fakes.game.send(.notRunning) }

        #expect(writes == [.write(slider, m1.id)])
        #expect(sut.status == .waitingForGame)
    }

    @Test("21. A per-device value set by another tool is given back, not the system value")
    func perDeviceOriginalKept() {
        let linearMouseValue: Int32 = 45_056
        let fakes = RawMouseFakes(mice: [m1: linearMouseValue])
        let sut = makeHoldingSUT(fakes)

        let writes = fakes.writes { fakes.game.send(.notRunning) }

        #expect(writes == [.write(linearMouseValue, m1.id)])
        #expect(sut.status == .waitingForGame)
    }

    @Test("22. Someone restored before us: no write, entry dropped")
    func someoneRestoredFirst() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        fakes.externalWrite(system, to: m1)

        let writes = fakes.writes { fakes.game.send(.notRunning) }

        #expect(writes.isEmpty)
        #expect(fakes.journal.stored == .none)
        #expect(sut.status == .waitingForGame)
    }

    @Test("Policy change to while-running takes effect at once")
    func policyChange() {
        let fakes = RawMouseFakes(game: .background)
        let sut = makeHoldingSUT(fakes)
        fakes.game.send(.background)

        let writes = fakes.writes { sut.setPolicy(.whileRunning) }

        #expect(writes == [.write(-1, m1.id)])
        #expect(sut.policy == .whileRunning)
    }

    @Test("Restore Now mid-match restores and stays released until the next match")
    func restoreNowSuspendsUntilMatchEnds() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)

        let restoreWrites = fakes.writes { sut.restoreNow() }
        let tickWrites = fakes.writes { fakes.timer.fire() }
        fakes.game.send(.notRunning)
        let nextMatchWrites = fakes.writes { fakes.game.send(.frontmost) }

        #expect(restoreWrites == [.write(system, m1.id)])
        #expect(tickWrites.isEmpty)
        #expect(nextMatchWrites == [.write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("Restore Now survives an alt-tab: background and back to the match write nothing")
    func restoreNowSurvivesAltTab() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        sut.restoreNow()

        let writes = fakes.writes {
            fakes.game.send(.background)
            fakes.game.send(.frontmost)
        }

        #expect(writes.isEmpty)
        #expect(fakes.devices.values[m1.id] == system)
        #expect(sut.status == .waitingForGame)
    }
}

// MARK: - Helpers

private extension RawMouseControllerAdoptionTests {

    func makeHoldingSUT(_ fakes: RawMouseFakes) -> RawMouseController {
        let sut = RawMouseController(environment: fakes.environment)
        fakes.routeGameChanges(to: sut)
        sut.setEnabled(true)
        sut.launch()
        fakes.game.send(.frontmost)
        return sut
    }
}
