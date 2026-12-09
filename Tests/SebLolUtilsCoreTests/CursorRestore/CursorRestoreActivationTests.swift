import SebLolUtilsCore
import Testing

@Suite("Cursor Restore: watching only while the match is frontmost")
@MainActor
struct CursorRestoreActivationTests {

    private let match = CursorRestoreFakes.match

    @Test("Off by default: a frontmost match starts no timer and reads no cursor")
    func offByDefault() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext(league: match.league))

        #expect(!fakes.timer.isRunning)
        #expect(fakes.probe.reads == 0)
    }

    @Test("On with the match frontmost: polls at 4 Hz")
    func watchesAtFourHertz() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)

        sut.launch(match)

        #expect(fakes.timer.interval == 0.25)
    }

    @Test(
        "Match in the background: no timer, under either activation policy",
        arguments: ActivationPolicy.allCases,
    )
    func backgroundStops(policy: ActivationPolicy) {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        sut.reconcile(FeatureContext(
            league: LeagueState(match: .background, isClientOpen: true),
            policy: policy,
            isEnabled: true,
        ))

        #expect(!fakes.timer.isRunning)
    }

    @Test("Accessibility missing: no timer, no press")
    func permissionMissing() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        var context = match
        context.hasPermissions = false

        sut.launch(context)

        #expect(!fakes.timer.isRunning)
        #expect(sut.descriptor.permissions == [.accessibility])
    }

    @Test("Toggle off mid-match: the timer stops and nothing is pressed")
    func toggleOff() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.poll(FakeCursorProbe.league)
        fakes.poll(FakeCursorProbe.arrow)

        sut.reconcile(FeatureContext(league: match.league))
        fakes.poll(FakeCursorProbe.arrow)

        #expect(!fakes.timer.isRunning)
        #expect(fakes.keys.presses == 0)
    }

    @Test("Mac asleep: the timer stops")
    func sleepStops() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        var asleep = match
        asleep.isSleeping = true

        sut.reconcile(asleep)

        #expect(!fakes.timer.isRunning)
    }

    @Test("Back from the background: the League cursor must be seen again before a press")
    func focusLossForgetsSighting() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.poll(FakeCursorProbe.league)

        sut.reconcile(FeatureContext(league: LeagueState(match: .background, isClientOpen: true), isEnabled: true))
        sut.reconcile(match)
        fakes.poll(FakeCursorProbe.arrow)
        fakes.poll(FakeCursorProbe.arrow)

        #expect(fakes.keys.presses == 0)
    }

    @Test("Quit: the timer stops")
    func shutdownStops() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        sut.shutdown()

        #expect(!fakes.timer.isRunning)
    }

    @Test("Status changes are reported; the same context again is not")
    func reportsChanges() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        var changes = 0
        sut.onChange = { changes += 1 }

        sut.launch(match)
        sut.reconcile(match)

        #expect(changes == 1)
    }
}

// MARK: - Private

private extension CursorRestoreActivationTests {

    func makeSUT(_ fakes: CursorRestoreFakes) -> CursorRestoreFeature {
        CursorRestoreFeature(environment: fakes.environment)
    }
}
