import SebLolUtilsCore

/// The fakes one Cursor Restore test needs, plus `poll(_:)`: put a cursor on screen, let 0.25 s pass, fire the timer.
@MainActor
final class CursorRestoreFakes {

    static let match = FeatureContext(league: LeagueState(match: .frontmost, isClientOpen: true), isEnabled: true)

    let probe = FakeCursorProbe()
    let keys = SpyKeyPoster()
    let buttons = FakeMouseButtons()
    let clock = FakeClock()
    let timer = FakeTimer()
    let logger = SpyLogSink()

    // MARK: - Public

    var environment: CursorRestoreEnvironment {
        CursorRestoreEnvironment(probe: probe, keys: keys, buttons: buttons, clock: clock, timer: timer, logger: logger)
    }

    func poll(_ shape: CursorShape?, after seconds: Double = CursorRestoreFeature.pollInterval) {
        probe.shape = shape
        clock.advance(by: seconds)
        timer.fire()
    }

    /// League cursor, then the arrow for two polls: the flip that triggers a press.
    func flip() {
        poll(FakeCursorProbe.league)
        poll(FakeCursorProbe.arrow)
        poll(FakeCursorProbe.arrow)
    }
}
