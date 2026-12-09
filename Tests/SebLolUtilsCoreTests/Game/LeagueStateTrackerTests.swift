import SebLolUtilsCore
import Testing

@MainActor
@Suite("League state tracker")
struct LeagueStateTrackerTests {

    let source = FakeLeagueProcessSource()
    let timer = FakeTimer()
    let game = RunningApp(pid: 42, bundleID: KnownBundleIDs.gameClient)
    let finder = RunningApp(pid: 5, bundleID: "com.apple.finder")
    let fullscreen = [
        WindowEntry(pid: 42, bounds: ScreenRect(x: 0, y: 0, width: 1920, height: 1080), layer: 2_147_483_628, alpha: 1),
    ]

    @Test("No game: no poll, no window reads")
    func idle() {
        source.running = [finder]
        source.frontmost = finder

        let sut = LeagueStateTracker(source: source, timer: timer)

        #expect(sut.state.match == .notRunning)
        #expect(!timer.isRunning)
        #expect(source.windowReads == 0)
    }

    @Test("Polls once a second while the game runs and stops after it exits")
    func pollWhileRunning() {
        source.running = [game, finder]
        source.frontmost = finder
        let sut = LeagueStateTracker(source: source, timer: timer)
        #expect(timer.interval == LeagueStateTracker.pollInterval)

        source.running = [finder]
        sut.update(.terminated(pid: 42))

        #expect(!timer.isRunning)
        #expect(sut.state.match == .notRunning)
    }

    @Test("Minimizing a fullscreen match is noticed by the poll, with no notification")
    func minimizeWithoutNotification() {
        source.running = [game]
        source.frontmost = game
        source.windows = fullscreen
        let sut = LeagueStateTracker(source: source, timer: timer)
        var reported: [GameState] = []
        sut.onChange = { reported.append($0.match) }
        #expect(sut.state.match == .frontmost)

        source.windows = []
        timer.fire()
        source.windows = fullscreen
        timer.fire()

        #expect(reported == [.background, .frontmost])
    }

    @Test("An unchanged tick reports nothing")
    func unchangedTick() {
        source.running = [game]
        source.frontmost = game
        source.windows = fullscreen
        let sut = LeagueStateTracker(source: source, timer: timer)
        var reports = 0
        sut.onChange = { _ in reports += 1 }

        timer.fire()

        #expect(reports == 0)
    }

    @Test("The window list is read only while GameClient is frontmost")
    func windowsReadOnlyWhenFrontmost() {
        source.running = [game, finder]
        source.frontmost = finder
        let sut = LeagueStateTracker(source: source, timer: timer)

        timer.fire()
        #expect(source.windowReads == 0)

        source.windows = fullscreen
        sut.update(.activated(game))

        #expect(source.windowReads == 1)
        #expect(sut.state.match == .frontmost)
    }
}
