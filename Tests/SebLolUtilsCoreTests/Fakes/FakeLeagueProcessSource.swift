import SebLolUtilsCore

final class FakeLeagueProcessSource: LeagueProcessSource {

    var running: [RunningApp] = []
    var frontmost: RunningApp?
    var windows: [WindowEntry] = []
    private(set) var windowReads = 0

    func runningApps() -> [RunningApp] {
        running
    }

    func frontmostApp() -> RunningApp? {
        frontmost
    }

    func onScreenWindows() -> [WindowEntry] {
        windowReads += 1
        return windows
    }
}
