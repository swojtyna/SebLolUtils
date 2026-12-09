import SebLolUtilsCore
import Testing

@Suite("Hot corners: launch recovery")
struct HotCornersFeatureRecoveryTests {

    private let original = HotCornerOriginal(corner: .bottomRight, setting: HotCornersFakes.missionControl)

    @Test("A journal from an earlier boot is restored (persistent scope) with one Dock restart and a notice")
    func restoresAcrossBoots() {
        let fakes = HotCornersFakes([.bottomRight: .disabled], stored: HotCornersFakes.record([original]))
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.corners.current[.bottomRight] == HotCornersFakes.missionControl)
        #expect(fakes.dock.restarts == 1)
        #expect(fakes.journaled == nil)
        #expect(sut.notice == .restoredAfterCrash)
    }

    @Test("A corner changed while the app was gone is left alone; the journal is still cleared")
    func userChangedWhileGone() {
        let desktop = HotCornerSetting(action: 4, modifier: 0)
        let fakes = HotCornersFakes([.bottomRight: desktop], stored: HotCornersFakes.record([original]))
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.corners.current[.bottomRight] == desktop)
        #expect(fakes.dock.restarts == 0)
        #expect(fakes.journaled == nil)
    }

    @Test("The game still runs with the toggle on: the run is adopted, no writes, restored when it ends")
    func adopts() {
        let fakes = HotCornersFakes([.bottomRight: .disabled], stored: HotCornersFakes.record([original]))
        let sut = makeSUT(fakes)

        sut.launch(HotCornersFakes.inGame)
        sut.reconcile(HotCornersFakes.inGame)
        let adopted = sut.status
        sut.reconcile(HotCornersFakes.gameOver)

        #expect(adopted == .active(count: 1))
        #expect(fakes.corners.writes.count == 1)
        #expect(fakes.dock.restarts == 1)
        #expect(fakes.corners.current[.bottomRight] == HotCornersFakes.missionControl)
    }

    @Test("A corrupt journal is moved aside: no writes, a notice")
    func corrupt() {
        let fakes = HotCornersFakes([.bottomRight: .disabled], stored: .corrupt)
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())
        let shown = sut.notice
        sut.perform(.clearNotice)
        let cleared = sut.notice

        #expect(fakes.corners.writes.isEmpty)
        #expect(fakes.journal.stored == .none)
        #expect(shown == .corruptRecordMovedAside)
        #expect(cleared == nil)
    }

    @Test("A failed crash restore stays in the journal and shows Restore Now")
    func failedRecovery() {
        let fakes = HotCornersFakes([.bottomRight: .disabled], stored: HotCornersFakes.record([original]))
        fakes.corners.failWrites = true
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(sut.status == .restorePending)
        #expect(sut.notice == nil)
        #expect(fakes.journaled == [original])
    }

    // MARK: - Helpers

    private func makeSUT(_ fakes: HotCornersFakes) -> HotCornersFeature {
        HotCornersFeature(environment: fakes.environment)
    }
}
