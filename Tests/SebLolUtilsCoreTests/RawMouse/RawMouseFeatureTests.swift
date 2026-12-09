import SebLolUtilsCore
import Testing

@Suite("Raw mouse feature adapter")
struct RawMouseFeatureTests {

    private let m1 = RawMouseFakes.m1
    private let match = LeagueState(match: .frontmost, isClientOpen: true)

    @Test("Launch with the toggle on during a match adopts a recovered session without writes")
    func launchAdopts() {
        let fakes = RawMouseFakes(
            mice: [m1: -1],
            game: .frontmost,
            stored: RawMouseFakes.record([RawMouseFakes.entry(m1, original: 1_000)]),
        )
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext(league: match, isEnabled: true))

        #expect(fakes.devices.writes.isEmpty)
        #expect(fakes.recorded == [RawMouseFakes.entry(m1, original: 1_000)])
        #expect(sut.presentation(for: FeatureContext(league: match, isEnabled: true)).activity == .active)
    }

    @Test("Launch with the toggle off restores a crashed session and shows the notice")
    func launchRestores() {
        let stored = RawMouseFakes.record([RawMouseFakes.entry(m1, original: 1_000)])
        let fakes = RawMouseFakes(mice: [m1: -1], stored: stored)
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.devices.writes == [.write(1_000, m1.id)])
        #expect(sut.presentation(for: FeatureContext()).notice?.hasPrefix("✓ Restored mouse acceleration") == true)
    }

    @Test("Reconcile applies the toggle during a match; the same context again writes nothing")
    func reconcileIsIdempotent() {
        let fakes = RawMouseFakes(game: .frontmost)
        let sut = makeSUT(fakes)
        sut.launch(FeatureContext(league: match))
        let context = FeatureContext(league: match, isEnabled: true)

        sut.reconcile(context)
        let again = fakes.writes { sut.reconcile(context) }

        #expect(fakes.devices.values[m1.id] == -1)
        #expect(again.isEmpty)
    }

    @Test("Turning the toggle off restores at once")
    func toggleOff() {
        let fakes = RawMouseFakes(game: .frontmost)
        let sut = makeSUT(fakes)
        sut.launch(FeatureContext(league: match, isEnabled: true))

        sut.reconcile(FeatureContext(league: match))

        #expect(fakes.devices.values[m1.id] == RawMouseFakes.systemValue)
    }

    @Test("A game change reaches the controller through reconcile")
    func gameChange() {
        let fakes = RawMouseFakes()
        let sut = makeSUT(fakes)
        sut.launch(FeatureContext(isEnabled: true))

        fakes.game.send(.frontmost)
        sut.reconcile(FeatureContext(league: match, isEnabled: true))

        #expect(fakes.devices.values[m1.id] == -1)
    }

    @Test("The policy comes from the context: in the background only while-running holds")
    func policy() {
        let fakes = RawMouseFakes(game: .background)
        let sut = makeSUT(fakes)
        let background = LeagueState(match: .background, isClientOpen: true)
        sut.launch(FeatureContext(league: background, isEnabled: true))
        let before = fakes.devices.values[m1.id]

        sut.reconcile(FeatureContext(league: background, policy: .whileRunning, isEnabled: true))

        #expect(before == RawMouseFakes.systemValue)
        #expect(fakes.devices.values[m1.id] == -1)
    }

    @Test("Restore Now during a match releases and stays released")
    func restoreNow() {
        let fakes = RawMouseFakes(game: .frontmost)
        let sut = makeSUT(fakes)
        let context = FeatureContext(league: match, isEnabled: true)
        sut.launch(context)

        sut.perform(.restoreNow)
        fakes.timer.fire()
        sut.reconcile(context)

        #expect(fakes.devices.values[m1.id] == RawMouseFakes.systemValue)
    }

    @Test("Retry forgets a failed write and tries again")
    func retry() {
        let fakes = RawMouseFakes(game: .frontmost)
        fakes.devices.failWrites = [m1.id]
        let sut = makeSUT(fakes)
        let context = FeatureContext(league: match, isEnabled: true)
        sut.launch(context)
        let failed = sut.presentation(for: context).activity
        fakes.devices.failWrites = []

        sut.perform(.retry)

        #expect(failed == .attention)
        #expect(fakes.devices.values[m1.id] == -1)
    }

    @Test("Controller changes are reported through onChange")
    func forwardsChanges() {
        let fakes = RawMouseFakes(game: .frontmost)
        let sut = makeSUT(fakes)
        var changes = 0
        sut.onChange = { changes += 1 }
        sut.launch(FeatureContext(league: match))

        sut.reconcile(FeatureContext(league: match, isEnabled: true))

        #expect(changes >= 1)
    }

    @Test("Shutdown restores synchronously")
    func shutdown() {
        let fakes = RawMouseFakes(game: .frontmost)
        let sut = makeSUT(fakes)
        sut.launch(FeatureContext(league: match, isEnabled: true))

        sut.shutdown()

        #expect(fakes.devices.values[m1.id] == RawMouseFakes.systemValue)
        #expect(fakes.recorded.isEmpty)
    }

    @Test("Diagnostics list the mouse values from the device service")
    func diagnostics() {
        let fakes = RawMouseFakes(game: .frontmost)
        let sut = makeSUT(fakes)
        sut.launch(FeatureContext(league: match, isEnabled: true))

        let lines = sut.diagnostics()

        #expect(lines.first == "Raw Mouse: on, status active on 1 device(s)")
        #expect(lines.contains("  1. vendor ? product ? HIDMouseAcceleration = -1"))
    }
}

// MARK: - Helpers

private extension RawMouseFeatureTests {

    func makeSUT(_ fakes: RawMouseFakes) -> RawMouseFeature {
        RawMouseFeature(controller: RawMouseController(environment: fakes.environment), devices: fakes.devices)
    }
}
