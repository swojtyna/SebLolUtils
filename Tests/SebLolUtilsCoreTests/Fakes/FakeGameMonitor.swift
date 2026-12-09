import SebLolUtilsCore

final class FakeGameMonitor: GameMonitor {

    private(set) var state: LeagueState
    var onChange: ((LeagueState) -> Void)?

    init(state: GameState = .notRunning, isClientOpen: Bool = false) {
        self.state = LeagueState(match: state, isClientOpen: isClientOpen)
    }

    /// Changes only the match client, keeping the lobby flag.
    func send(_ match: GameState) {
        send(LeagueState(match: match, isClientOpen: state.isClientOpen))
    }

    func send(_ newState: LeagueState) {
        state = newState
        onChange?(newState)
    }
}
