import SebLolUtilsCore
import Testing

@Suite("Hot corners: restore")
struct HotCornersFeatureRestoreTests {

    private let missionControl = HotCornersFakes.missionControl

    @Test("Game quits: original written back, journal cleared, one more Dock restart")
    func gameQuits() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)

        sut.reconcile(HotCornersFakes.gameOver)

        #expect(fakes.corners.current[.bottomRight] == missionControl)
        #expect(fakes.journaled == nil)
        #expect(fakes.dock.restarts == 2)
        #expect(fakes.termination.calls == [false, true])
        #expect(sut.status == .waitingForGame)
    }

    @Test("A corner absent before the game is neither journaled nor written")
    func absentCornerUntouched() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)

        sut.reconcile(HotCornersFakes.gameOver)

        #expect(fakes.corners.current[.topLeft] == nil)
        #expect(fakes.corners.writes.allSatisfy { $0[.topLeft] == nil })
    }

    @Test("The user sets a new action during the game: the user wins, no write and no Dock restart for it")
    func userWins() {
        let desktop = HotCornerSetting(action: 4, modifier: 0)
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)
        fakes.corners.current[.bottomRight] = desktop

        sut.reconcile(HotCornersFakes.gameOver)

        #expect(fakes.corners.current[.bottomRight] == desktop)
        #expect(fakes.corners.writes.count == 1)
        #expect(fakes.dock.restarts == 1)
        #expect(fakes.journaled == nil)
    }

    @Test("A corner the user added during the session is not zeroed when the game moves to the front again")
    func userAddedCornerKept() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)
        fakes.corners.current[.topLeft] = missionControl

        sut.reconcile(HotCornersFakes.inBackground)
        sut.reconcile(HotCornersFakes.inGame)

        #expect(fakes.corners.current[.topLeft] == missionControl)
    }

    @Test("Toggle off in the lobby restores at once; on again re-applies")
    func toggleOffMidGame() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)

        sut.reconcile(FeatureContext(league: HotCornersFakes.lobby.league))
        let afterOff = fakes.corners.current[.bottomRight]
        sut.reconcile(HotCornersFakes.lobby)

        #expect(afterOff == missionControl)
        #expect(fakes.corners.current[.bottomRight] == .disabled)
        #expect(fakes.dock.restarts == 3)
    }

    @Test("Restore Now gives back during the session and stays paused until League quits")
    func restoreNow() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)

        sut.perform(.restoreNow)
        sut.reconcile(HotCornersFakes.lobby)
        let paused = sut.status
        sut.reconcile(HotCornersFakes.gameOver)
        sut.reconcile(HotCornersFakes.lobby)

        #expect(paused == .paused)
        #expect(fakes.dock.restarts == 3)
        #expect(sut.status == .active(count: 1))
    }

    @Test("Restore fails: kept in the journal with a Restore Now warning; Restore Now retries")
    func restoreFails() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)
        fakes.corners.failWrites = true

        sut.reconcile(HotCornersFakes.gameOver)
        let pending = sut.status

        fakes.corners.failWrites = false
        sut.perform(.restoreNow)

        #expect(pending == .restorePending)
        #expect(fakes.corners.current[.bottomRight] == missionControl)
        #expect(fakes.journaled == nil)
        #expect(sut.status == .waitingForGame)
    }

    @Test("Shutdown restores synchronously; a failed restore stays in the journal")
    func shutdown() {
        let restored = HotCornersFakes([.bottomRight: missionControl])
        let failing = HotCornersFakes([.bottomRight: missionControl])
        let first = makeSUT(restored)
        let second = makeSUT(failing)
        first.reconcile(HotCornersFakes.lobby)
        second.reconcile(HotCornersFakes.lobby)
        failing.corners.failWrites = true

        first.shutdown()
        second.shutdown()

        #expect(restored.corners.current[.bottomRight] == missionControl)
        #expect(restored.journaled == nil)
        #expect(failing.journaled == [HotCornerOriginal(corner: .bottomRight, setting: missionControl)])
    }

    // MARK: - Helpers

    private func makeSUT(_ fakes: HotCornersFakes) -> HotCornersFeature {
        HotCornersFeature(environment: fakes.environment)
    }
}
