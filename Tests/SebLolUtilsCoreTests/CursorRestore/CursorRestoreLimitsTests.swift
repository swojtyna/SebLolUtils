import SebLolUtilsCore
import Testing

@Suite("Cursor Restore: rate limit and giving up")
@MainActor
struct CursorRestoreLimitsTests {

    private let match = CursorRestoreFakes.match

    @Test("Arrow stays after the press: the next press waits for the 5 s cooldown")
    func cooldownBeforeRetry() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.flip()

        fakes.poll(FakeCursorProbe.arrow, after: 4.5)
        let beforeCooldown = fakes.keys.presses
        fakes.poll(FakeCursorProbe.arrow, after: 0.5)

        #expect(beforeCooldown == 1)
        #expect(fakes.keys.presses == 2)
    }

    @Test("A second flip within 5 s of a press waits for the cooldown")
    func cooldownAcrossFlips() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.flip()

        fakes.flip()
        let withinCooldown = fakes.keys.presses
        fakes.poll(FakeCursorProbe.arrow, after: 5)

        #expect(withinCooldown == 1)
        #expect(fakes.keys.presses == 2)
        #expect(sut.diagnostics().joined().contains("cooldownWaits=1"))
    }

    @Test("Three presses in a row without the League cursor coming back: stops and shows a warning")
    func givesUpAfterThreeFailures() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        failThreeTimes(fakes)
        fakes.poll(FakeCursorProbe.arrow, after: 10)

        #expect(fakes.keys.presses == 3)
        #expect(!fakes.timer.isRunning)
        #expect(sut.presentation(for: match).activity == .attention)
        #expect(sut.presentation(for: match).warnings.count == 1)
        #expect(fakes.logger.entries.last?.level == .error)
    }

    @Test("A success between failures resets the count: no stop")
    func successResetsFailures() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.flip()
        fakes.poll(FakeCursorProbe.arrow, after: 5) // first failure, second press

        fakes.poll(FakeCursorProbe.league) // restored
        fakes.poll(FakeCursorProbe.arrow, after: 5)
        fakes.poll(FakeCursorProbe.arrow)
        fakes.poll(FakeCursorProbe.arrow, after: 5)

        #expect(fakes.timer.isRunning)
        #expect(sut.diagnostics().joined().contains("restored=1 failures=2"))
    }

    @Test("Failures spread over more than a minute never stop it")
    func failuresOutsideWindow() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.flip()

        for _ in 0..<4 {
            fakes.poll(FakeCursorProbe.arrow, after: 31)
        }

        #expect(fakes.timer.isRunning)
        #expect(fakes.keys.presses == 5)
    }

    @Test("macOS refuses the key press three times: counted as failures and stops")
    func refusedPresses() {
        let fakes = CursorRestoreFakes()
        fakes.keys.succeeds = false
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.flip()

        fakes.poll(FakeCursorProbe.arrow, after: 5)
        fakes.poll(FakeCursorProbe.arrow, after: 5)

        #expect(fakes.keys.presses == 3)
        #expect(!fakes.timer.isRunning)
        #expect(sut.diagnostics().joined().contains("postFailures=3"))
    }

    @Test("Try Again after a stop: watches again")
    func retryAfterStop() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        failThreeTimes(fakes)

        sut.perform(.retry)

        #expect(fakes.timer.isRunning)
        #expect(sut.presentation(for: match).warnings.isEmpty)
    }

    @Test("The match ends after a stop: the next match watches again")
    func matchEndClearsStop() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        failThreeTimes(fakes)

        sut.reconcile(FeatureContext(isEnabled: true))
        sut.reconcile(match)

        #expect(fakes.timer.isRunning)
    }
}

// MARK: - Private

private extension CursorRestoreLimitsTests {

    func makeSUT(_ fakes: CursorRestoreFakes) -> CursorRestoreFeature {
        CursorRestoreFeature(environment: fakes.environment)
    }

    /// Flip, then the arrow stays: presses at 0, 5 and 10 s; the third is found failed one second later.
    func failThreeTimes(_ fakes: CursorRestoreFakes) {
        fakes.flip()
        fakes.poll(FakeCursorProbe.arrow, after: 5)
        fakes.poll(FakeCursorProbe.arrow, after: 5)
        fakes.poll(FakeCursorProbe.arrow, after: 1)
    }
}
