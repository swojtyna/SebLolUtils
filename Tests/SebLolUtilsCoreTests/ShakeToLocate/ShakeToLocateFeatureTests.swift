import SebLolUtilsCore
import Testing

@Suite("Shake to Locate: apply and restore during a match")
@MainActor
struct ShakeToLocateFeatureTests {

    private let match = FeatureContext(league: LeagueState(match: .frontmost, isClientOpen: true), isEnabled: true)
    private let noGame = FeatureContext(isEnabled: true)

    @Test("Off by default: a match with the toggle off makes no calls")
    func offByDefault() {
        let fakes = ShakeToLocateFakes()
        let sut = makeSUT(fakes)
        sut.launch(FeatureContext())

        sut.reconcile(FeatureContext(league: match.league))

        #expect(fakes.service.calls.isEmpty)
        #expect(fakes.journal.operations.isEmpty)
    }

    @Test("Match frontmost: the original is journaled before shake is turned off")
    func appliesWriteAhead() {
        let fakes = ShakeToLocateFakes(stored: .enabled)
        let sut = makeSUT(fakes)
        sut.launch(noGame)

        sut.reconcile(match)

        #expect(fakes.savedRecords == [ShakeToLocateFakes.record(.enabled)])
        #expect(fakes.service.calls == [.setDisabled(true)])
        #expect(fakes.service.journaledAtWrite == [true])
        #expect(fakes.termination.calls == [false])
        #expect(sut.presentation(for: match).activity == .active)
    }

    @Test("Reconcile is idempotent: the same context again writes nothing")
    func idempotent() {
        let fakes = ShakeToLocateFakes()
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)

        sut.reconcile(match)

        #expect(fakes.service.calls == [.setDisabled(true)])
        #expect(fakes.savedRecords.count == 1)
    }

    @Test("Shake already off in System Settings: no call, no journal, the user's setting stays")
    func alreadyOff() {
        let fakes = ShakeToLocateFakes(stored: .disabled)
        let sut = makeSUT(fakes)
        sut.launch(noGame)

        sut.reconcile(match)
        sut.reconcile(noGame)

        #expect(fakes.service.calls.isEmpty)
        #expect(fakes.journal.operations.isEmpty)
        #expect(fakes.service.stored == .disabled)
    }

    @Test("A preference value of an unknown type is left alone")
    func unrecognizedLeftAlone() {
        let fakes = ShakeToLocateFakes(stored: .unrecognized)
        let sut = makeSUT(fakes)
        sut.launch(noGame)

        sut.reconcile(match)

        #expect(fakes.service.calls.isEmpty)
        #expect(fakes.journal.operations.isEmpty)
    }

    @Test("Game loses focus: shake comes back and the journal is cleared")
    func restoresOnFocusLoss() {
        let fakes = ShakeToLocateFakes(stored: .enabled)
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)

        sut.reconcile(FeatureContext(league: LeagueState(match: .background, isClientOpen: true), isEnabled: true))

        #expect(fakes.service.calls == [.setDisabled(true), .setDisabled(false)])
        #expect(fakes.service.stored == .enabled)
        #expect(fakes.journal.stored == .none)
        #expect(fakes.termination.calls == [false, true])
    }

    @Test("Preference absent before the match: restore turns shake on and deletes the key again")
    func restoresAbsent() {
        let fakes = ShakeToLocateFakes(stored: .absent)
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)

        sut.reconcile(noGame)

        #expect(fakes.service.calls == [.setDisabled(true), .setDisabled(false), .removePreference])
        #expect(fakes.service.stored == .absent)
    }

    @Test("User turns shake back on mid-match: the user wins, no reapply until the match ends")
    func userOverrideWins() {
        let fakes = ShakeToLocateFakes()
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)
        fakes.service.stored = .enabled

        sut.reconcile(match)
        sut.reconcile(noGame)

        #expect(fakes.service.calls == [.setDisabled(true)])
        #expect(fakes.journal.stored == .none)
        #expect(fakes.termination.calls == [false, true])
    }

    @Test("After a user override the next match applies again")
    func overrideLastsOneMatch() {
        let fakes = ShakeToLocateFakes()
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)
        fakes.service.stored = .enabled
        sut.reconcile(match)

        sut.reconcile(noGame)
        sut.reconcile(match)

        #expect(fakes.service.calls == [.setDisabled(true), .setDisabled(true)])
    }

    @Test("Journal cannot be written: nothing is changed and a warning is shown")
    func journalFailure() {
        let service = FakeFindCursorService()
        let sut = ShakeToLocateFeature(
            service: service,
            journal: UnwritableJournal<ShakeToLocateRecord>(),
            bootSessionID: ShakeToLocateFakes.boot,
            termination: SpyTerminationGuard(),
            logger: SpyLogSink(),
            clock: FakeClock(),
        )
        sut.launch(noGame)

        sut.reconcile(match)

        #expect(service.calls.isEmpty)
        #expect(sut.presentation(for: match).activity == .attention)
    }

    @Test("The call has no effect: journal cleared, warning, no retry until Try Again")
    func applyFailsNoStorm() {
        let fakes = ShakeToLocateFakes()
        fakes.service.ignoresWrites = true
        let sut = makeSUT(fakes)
        sut.launch(noGame)

        sut.reconcile(match)
        sut.reconcile(match)

        #expect(fakes.service.calls == [.setDisabled(true)])
        #expect(fakes.journal.stored == .none)
        let retry = MenuAction.feature(.shakeToLocate, .retry)
        #expect(sut.presentation(for: match).warnings.first?.kind
            == .warning(title: "⚠︎ Couldn't turn off Shake to Locate · Try Again", action: retry))
    }

    @Test("Try Again after a failed apply tries once more")
    func retryApplies() {
        let fakes = ShakeToLocateFakes()
        fakes.service.ignoresWrites = true
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)
        fakes.service.ignoresWrites = false

        sut.perform(.retry)

        #expect(fakes.service.calls == [.setDisabled(true), .setDisabled(true)])
        #expect(sut.presentation(for: match).activity == .active)
    }

    @Test("Sleep during a match restores; wake reapplies while the match is still frontmost")
    func sleepAndWake() {
        let fakes = ShakeToLocateFakes()
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)
        var asleep = match
        asleep.isSleeping = true

        sut.reconcile(asleep)
        sut.reconcile(match)

        #expect(fakes.service.calls == [.setDisabled(true), .setDisabled(false), .setDisabled(true)])
    }

    @Test("Turning the toggle off mid-match restores at once")
    func toggleOff() {
        let fakes = ShakeToLocateFakes()
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)
        var off = match
        off.isEnabled = false

        sut.reconcile(off)

        #expect(fakes.service.stored == .enabled)
    }

    @Test("Shutdown while held restores synchronously")
    func shutdownRestores() {
        let fakes = ShakeToLocateFakes()
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)

        sut.shutdown()

        #expect(fakes.service.stored == .enabled)
        #expect(fakes.journal.stored == .none)
    }

    @Test("Restore Now gives shake back and keeps it until the match ends")
    func restoreNow() {
        let fakes = ShakeToLocateFakes()
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)

        sut.perform(.restoreNow)
        sut.reconcile(match)

        #expect(fakes.service.calls == [.setDisabled(true), .setDisabled(false)])
        #expect(sut.presentation(for: match).subtitle == "Paused until the match ends")
    }

    @Test("A restore that does not take keeps the journal and shows Restore Now; Restore Now retries")
    func restorePending() {
        let fakes = ShakeToLocateFakes()
        let sut = makeSUT(fakes)
        sut.launch(noGame)
        sut.reconcile(match)
        fakes.service.ignoresWrites = true
        sut.reconcile(noGame)
        let pending = sut.presentation(for: noGame)
        fakes.service.ignoresWrites = false

        sut.perform(.restoreNow)

        #expect(pending.activity == .attention)
        let restore = MenuAction.feature(.shakeToLocate, .restoreNow)
        #expect(pending.warnings.first?.kind
            == .warning(title: "⚠︎ Shake to Locate not restored · Restore Now", action: restore))
        #expect(fakes.service.stored == .enabled)
        #expect(fakes.journal.stored == .none)
    }

    @Test("Symbols missing: no calls at all")
    func unavailable() {
        let fakes = ShakeToLocateFakes(isAvailable: false)
        let sut = makeSUT(fakes)
        sut.launch(match)

        sut.reconcile(match)
        sut.shutdown()

        #expect(fakes.service.calls.isEmpty)
        #expect(fakes.journal.operations.isEmpty)
    }

    // MARK: - Helpers

    private func makeSUT(_ fakes: ShakeToLocateFakes) -> ShakeToLocateFeature {
        ShakeToLocateFeature(
            service: fakes.service,
            journal: fakes.journal,
            bootSessionID: ShakeToLocateFakes.boot,
            termination: fakes.termination,
            logger: fakes.logger,
            clock: fakes.clock,
        )
    }
}
