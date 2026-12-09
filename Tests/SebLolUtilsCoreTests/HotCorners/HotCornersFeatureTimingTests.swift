import SebLolUtilsCore
import Testing

/// ADR-024: the Dock is never restarted while the match is frontmost (a restart can throw a fullscreen match out of its
/// Space). Apply in the lobby or with the match in the background, keep for the whole League session, restore after
/// both League processes exit; anything wanted mid-match waits until the match is not frontmost.
@Suite("Hot corners: timing around the match (ADR-024)")
struct HotCornersFeatureTimingTests {

    private let missionControl = HotCornersFakes.missionControl

    @Test("P3 regression: ticking the box mid-match restarts nothing; applied once the match leaves the front")
    func enabledMidMatch() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        var off = HotCornersFakes.inGame
        off.isEnabled = false
        sut.launch(off)
        sut.reconcile(off)

        sut.reconcile(HotCornersFakes.inGame)
        let midMatch = (sut.status, fakes.dock.restarts, fakes.corners.writes.count)
        sut.reconcile(HotCornersFakes.inBackground)

        #expect(midMatch == (.applyDeferred, 0, 0))
        #expect(fakes.dock.restarts == 1)
        #expect(sut.status == .active(count: 1))
    }

    @Test("Launched mid-match: deferred; applied when the match ends with the client open, kept in the lobby")
    func launchedMidMatch() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)

        sut.launch(HotCornersFakes.inGame)
        sut.reconcile(HotCornersFakes.inGame)
        let restartsMidMatch = fakes.dock.restarts
        sut.reconcile(HotCornersFakes.lobby)
        sut.reconcile(HotCornersFakes.lobby)

        #expect(restartsMidMatch == 0)
        #expect(fakes.dock.restarts == 1)
        #expect(fakes.corners.current[.bottomRight] == .disabled)
    }

    @Test("Lobby applies; the match and the lobby after it keep; restored only after both League processes exit")
    func wholeSession() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)

        sut.reconcile(HotCornersFakes.lobby)
        sut.reconcile(HotCornersFakes.inGame)
        sut.reconcile(HotCornersFakes.lobby)
        let afterMatch = fakes.corners.current[.bottomRight]
        sut.reconcile(HotCornersFakes.gameOver)

        #expect(afterMatch == .disabled)
        #expect(fakes.corners.current[.bottomRight] == missionControl)
        #expect(fakes.dock.restarts == 2)
    }

    @Test("Toggle off mid-match: restore waits for the match to leave the front, then restores once")
    func toggledOffMidMatch() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)
        var off = HotCornersFakes.inGame
        off.isEnabled = false

        sut.reconcile(off)
        let midMatch = (sut.status, fakes.corners.current[.bottomRight], fakes.dock.restarts)
        off.league = HotCornersFakes.inBackground.league
        sut.reconcile(off)

        #expect(midMatch == (.restoreDeferred(count: 1), .disabled, 1))
        #expect(fakes.corners.current[.bottomRight] == missionControl)
        #expect(fakes.dock.restarts == 2)
        #expect(fakes.journaled == nil)
    }

    @Test("Try Again mid-match is deferred too")
    func retryMidMatch() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        fakes.journal.failSave = true
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)
        sut.reconcile(HotCornersFakes.inGame)
        fakes.journal.failSave = false

        sut.perform(.retry)
        let restartsMidMatch = fakes.dock.restarts
        sut.reconcile(HotCornersFakes.inBackground)

        #expect(restartsMidMatch == 0)
        #expect(fakes.dock.restarts == 1)
    }

    @Test("Restore Now mid-match waits for the match to leave the front, then stays paused for the session")
    func restoreNowMidMatch() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)
        sut.reconcile(HotCornersFakes.inGame)

        sut.perform(.restoreNow)
        let midMatch = fakes.dock.restarts
        sut.reconcile(HotCornersFakes.lobby)

        #expect(midMatch == 1)
        #expect(fakes.dock.restarts == 2)
        #expect(sut.status == .paused)
    }

    @Test("Quitting the app mid-match still restores (nothing would be left to restore later)")
    func shutdownMidMatch() {
        let fakes = HotCornersFakes([.bottomRight: missionControl])
        let sut = makeSUT(fakes)
        sut.reconcile(HotCornersFakes.lobby)
        sut.reconcile(HotCornersFakes.inGame)

        sut.shutdown()

        #expect(fakes.corners.current[.bottomRight] == missionControl)
        #expect(fakes.journaled == nil)
    }

    @Test("Crash record found mid-match with the toggle off: restored, with the notice, after the match")
    func recoveryMidMatch() {
        let original = HotCornerOriginal(corner: .bottomRight, setting: missionControl)
        let fakes = HotCornersFakes([.bottomRight: .disabled], stored: HotCornersFakes.record([original]))
        let sut = makeSUT(fakes)
        var off = HotCornersFakes.inGame
        off.isEnabled = false

        sut.launch(off)
        let midMatch = (fakes.dock.restarts, fakes.termination.calls)
        sut.reconcile(FeatureContext(league: HotCornersFakes.lobby.league))

        #expect(midMatch == (0, [false]))
        #expect(fakes.corners.current[.bottomRight] == missionControl)
        #expect(fakes.dock.restarts == 1)
        #expect(sut.notice == .restoredAfterCrash)
    }

    // MARK: - Helpers

    private func makeSUT(_ fakes: HotCornersFakes) -> HotCornersFeature {
        HotCornersFeature(environment: fakes.environment)
    }
}
