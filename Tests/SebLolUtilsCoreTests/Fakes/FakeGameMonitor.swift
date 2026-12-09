import SebLolUtilsCore

final class FakeGameMonitor: GameMonitor {

    private(set) var state: GameState
    var onChange: ((GameState) -> Void)?

    init(state: GameState = .notRunning) {
        self.state = state
    }

    func send(_ newState: GameState) {
        state = newState
        onChange?(newState)
    }
}
