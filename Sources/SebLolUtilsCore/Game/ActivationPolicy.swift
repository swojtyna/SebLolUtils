/// When a game feature counts the game as active.
public enum ActivationPolicy: String, Codable, Sendable, CaseIterable {

    case whileFrontmost
    case whileRunning
}
