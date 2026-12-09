public enum SystemEvent: Equatable, Sendable {

    case willSleep
    case didWake
    case sessionResigned
    case sessionActivated
}
