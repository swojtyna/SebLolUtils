import SebLolUtilsCore
import Testing

@Suite("Hot corners: no place for the journal")
struct HotCornersNoJournalTests {

    @Test("Application Support unavailable: nothing written, no Dock restart, a warning instead (S-L5)")
    func disabledWithWarning() {
        let fakes = HotCornersFakes([.bottomRight: HotCornersFakes.missionControl])
        let sut = HotCornersFeature(environment: HotCornersEnvironment(
            corners: fakes.corners,
            dock: fakes.dock,
            journal: nil,
            termination: fakes.termination,
            logger: fakes.logger,
            bootSessionID: "boot-now",
        ))

        sut.launch(HotCornersFakes.lobby)
        sut.reconcile(HotCornersFakes.lobby)
        let presentation = sut.presentation(for: HotCornersFakes.lobby)

        #expect(fakes.corners.writes.isEmpty)
        #expect(fakes.dock.restarts == 0)
        #expect(sut.status == .noJournal)
        #expect(presentation.subtitle == "Off · nowhere to save your settings for restore")
        #expect(presentation.warnings.count == 1)
    }
}
