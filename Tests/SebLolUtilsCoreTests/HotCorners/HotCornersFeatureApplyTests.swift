import SebLolUtilsCore
import Testing

@Suite("Hot corners: apply")
struct HotCornersFeatureApplyTests {

    private let missionControl = HotCornersFakes.missionControl

    @Test("No corner with an action: nothing written, Dock not restarted, nothing journaled")
    func nothingToDisable() {
        let fakes = HotCornersFakes([.bottomRight: HotCornersFakes.noAction])
        let sut = makeSUT(fakes)

        sut.reconcile(HotCornersFakes.lobby)

        #expect(fakes.corners.writes.isEmpty)
        #expect(fakes.dock.restarts == 0)
        #expect(fakes.journal.saves == 0)
        #expect(sut.status == .active(count: 0))
    }

    @Test("A corner with an action is journaled before it is zeroed, then the Dock restarts once")
    func writeAhead() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        var journaledAtWrite: [HotCornerOriginal]?
        fakes.corners.onWrite = { journaledAtWrite = fakes.journaled }
        let sut = makeSUT(fakes)

        sut.reconcile(HotCornersFakes.lobby)

        #expect(journaledAtWrite == [HotCornerOriginal(corner: .bottomRight, setting: missionControl)])
        #expect(fakes.corners.current[.bottomRight] == .disabled)
        #expect(fakes.dock.restarts == 1)
        #expect(fakes.termination.calls == [false])
        #expect(sut.status == .active(count: 1))
    }

    @Test("Two corners are zeroed in one write with exactly one Dock restart")
    func batch() {
        let screenSaver = HotCornerSetting(action: 5, modifier: 1_048_576)
        let fakes = HotCornersFakes([
            .topLeft: screenSaver,
            .bottomRight: missionControl,
            .topRight: HotCornersFakes.noAction,
        ])
        let sut = makeSUT(fakes)

        sut.reconcile(HotCornersFakes.lobby)

        #expect(fakes.corners.writes == [[HotCorner.topLeft: HotCornerSetting.disabled, .bottomRight: .disabled]])
        #expect(fakes.dock.restarts == 1)
    }

    @Test("Whole League session: the match, ⌘Tab out and back, or the same context again write nothing more")
    func wholeRun() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)

        sut.reconcile(HotCornersFakes.lobby)
        sut.reconcile(HotCornersFakes.inGame)
        sut.reconcile(HotCornersFakes.inBackground)
        sut.reconcile(HotCornersFakes.inGame)
        sut.reconcile(HotCornersFakes.lobby)

        #expect(fakes.corners.writes.count == 1)
        #expect(fakes.dock.restarts == 1)
    }

    @Test("The match client in the background at launch counts as a running game")
    func backgroundStart() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)

        sut.reconcile(HotCornersFakes.inBackground)

        #expect(sut.status == .active(count: 1))
    }

    @Test("No League or toggle off: nothing applied; Mac at rest or session switch: a held session stays held")
    func notApplied() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        var asleep = HotCornersFakes.lobby
        asleep.isSleeping = true
        asleep.isSessionActive = false

        sut.reconcile(HotCornersFakes.gameOver)
        sut.reconcile(FeatureContext(league: HotCornersFakes.lobby.league))
        let writesBefore = fakes.corners.writes.count
        sut.reconcile(HotCornersFakes.lobby)
        sut.reconcile(asleep)

        #expect(writesBefore == 0)
        #expect(fakes.corners.writes.count == 1)
        #expect(sut.status == .active(count: 1))
    }

    @Test("Journal save fails: no corner written, no Dock restart, Try Again warning, no retry until asked")
    func journalFails() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        fakes.journal.failSave = true
        let sut = makeSUT(fakes)

        sut.reconcile(HotCornersFakes.lobby)
        sut.reconcile(HotCornersFakes.inBackground)

        #expect(fakes.corners.writes.isEmpty)
        #expect(fakes.dock.restarts == 0)
        #expect(sut.status == .applyFailed)
        #expect(sut.presentation(for: HotCornersFakes.lobby).warnings.count == 1)

        fakes.journal.failSave = false
        sut.perform(.retry)

        #expect(sut.status == .active(count: 1))
    }

    @Test("Writing the corners fails: originals stay, no Dock restart, journal cleared, Try Again warning")
    func writeFails() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        fakes.corners.failWrites = true
        let sut = makeSUT(fakes)

        sut.reconcile(HotCornersFakes.lobby)

        #expect(fakes.corners.current[.bottomRight] == missionControl)
        #expect(fakes.dock.restarts == 0)
        #expect(fakes.journaled == nil)
        #expect(fakes.termination.calls == [false, true])
        #expect(sut.status == .applyFailed)
    }

    @Test("Corners managed by a configuration profile: nothing written, status managed until the game quits")
    func managed() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        fakes.corners.managed = true
        let sut = makeSUT(fakes)

        sut.reconcile(HotCornersFakes.lobby)
        let during = sut.status
        sut.reconcile(HotCornersFakes.gameOver)

        #expect(fakes.corners.writes.isEmpty)
        #expect(fakes.journal.saves == 0)
        #expect(during == .managed)
        #expect(sut.status == .waitingForGame)
    }

    @Test("Diagnostics name the toggle, the status and corners by position only")
    func diagnostics() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)

        let lines = sut.diagnostics()

        #expect(lines == [
            "Hot Corners: enabled=true status=active(count: 1)",
            "Hot Corners: corners with an action now:  held=br",
        ])
    }

    // MARK: - Helpers

    private func makeSUT(_ fakes: HotCornersFakes) -> HotCornersFeature {
        HotCornersFeature(environment: fakes.environment)
    }
}
