import SebLolUtilsCore
import Testing

@Suite("Shake to Locate: no place for the journal")
@MainActor
struct ShakeToLocateNoJournalTests {

    @Test("Application Support unavailable: no calls during a match, a warning while enabled (S-L5)")
    func disabledWithWarning() {
        let fakes = ShakeToLocateFakes(stored: .enabled)
        let match = FeatureContext(league: LeagueState(match: .frontmost, isClientOpen: true), isEnabled: true)
        let sut = ShakeToLocateFeature(
            service: fakes.service,
            journal: nil,
            bootSessionID: ShakeToLocateFakes.boot,
            termination: fakes.termination,
            logger: fakes.logger,
            clock: fakes.clock,
        )

        sut.launch(match)
        sut.reconcile(match)
        let presentation = sut.presentation(for: match)
        sut.reconcile(FeatureContext())

        #expect(fakes.service.calls.isEmpty)
        #expect(presentation.subtitle == "Off · nowhere to save your setting for restore")
        #expect(presentation.warnings.count == 1)
        #expect(sut.presentation(for: FeatureContext()).warnings.isEmpty)
    }
}
