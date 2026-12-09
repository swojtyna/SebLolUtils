import Foundation
import SebLolUtilsCore
import Testing

@Suite("Raw mouse: another tool fighting")
struct RawMouseControllerConflictTests {

    private let m1 = RawMouseFakes.m1
    private let system = RawMouseFakes.systemValue
    private let flapping: Int32 = 45_056

    @Test("26. Fourth rewrite within 60 s is skipped; conflict; the flapping value is not the original")
    func conflictDetected() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)

        let writes = fakes.writes { externalWrites(fakes, count: 4, every: 5) }

        #expect(writes == Array(repeating: .write(-1, m1.id), count: 3))
        #expect(sut.status == .conflict(deviceName: "Mouse 1", suspectedApps: []))
        #expect(fakes.recorded == [RawMouseFakes.entry(m1, original: system)])
    }

    @Test("27. Rewrites older than 60 s fall out of the window")
    func windowSlides() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        externalWrites(fakes, count: 3, every: 10)
        fakes.clock.advance(by: 60)

        let writes = fakes.writes { externalWrites(fakes, count: 1, every: 0) }

        #expect(writes == [.write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }

    @Test("28. Conflict status names a running known pointer tool")
    func conflictHint() {
        let fakes = RawMouseFakes()
        fakes.system.bundleIDs = ["com.lujjjh.LinearMouse", "com.apple.finder"]
        let sut = makeHoldingSUT(fakes)

        externalWrites(fakes, count: 4, every: 5)

        #expect(sut.status == .conflict(deviceName: "Mouse 1", suspectedApps: ["LinearMouse"]))
    }

    @Test("In conflict, release leaves the other tool's value alone")
    func conflictReleaseDoesNotClobber() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        externalWrites(fakes, count: 4, every: 5)

        let writes = fakes.writes { fakes.game.send(.notRunning) }

        #expect(writes.isEmpty)
        #expect(fakes.journal.stored == .none)
        #expect(sut.status == .waitingForGame)
    }

    @Test("Retry after a conflict rewrites again")
    func retryAfterConflict() {
        let fakes = RawMouseFakes()
        let sut = makeHoldingSUT(fakes)
        externalWrites(fakes, count: 4, every: 5)

        let writes = fakes.writes { sut.retry() }

        #expect(writes == [.write(-1, m1.id)])
        #expect(sut.status == .active(deviceCount: 1))
    }
}

// MARK: - Helpers

private extension RawMouseControllerConflictTests {

    func makeHoldingSUT(_ fakes: RawMouseFakes) -> RawMouseController {
        let sut = RawMouseController(environment: fakes.environment)
        fakes.routeGameChanges(to: sut)
        sut.setEnabled(true)
        sut.launch()
        fakes.game.send(.frontmost)
        return sut
    }

    /// Another writer sets the flapping value, then the tick fires; repeated `count` times, `every` seconds apart.
    func externalWrites(_ fakes: RawMouseFakes, count: Int, every seconds: TimeInterval) {
        for _ in 0 ..< count {
            fakes.externalWrite(flapping, to: m1)
            fakes.timer.fire()
            fakes.clock.advance(by: seconds)
        }
    }
}
