@MainActor
public protocol GameMonitor: AnyObject {

    var state: GameState { get }
    var onChange: ((GameState) -> Void)? { get set }
}
