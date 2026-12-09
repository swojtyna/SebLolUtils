/// Publishes what is known about League: the match client (drives Raw Mouse) and whether the lobby client is open
/// (menu only).
@MainActor
public protocol GameMonitor: AnyObject {

    var state: LeagueState { get }
    var onChange: ((LeagueState) -> Void)? { get set }
}
