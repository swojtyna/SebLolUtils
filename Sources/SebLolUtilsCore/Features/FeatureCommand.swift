/// A menu command aimed at one feature (`MenuAction.feature(_:_:)`).
public enum FeatureCommand: Equatable, Sendable {

    /// Forget a failure and try again.
    case retry
    /// Give everything back now (and stay released until the match ends), or retry a pending restore.
    case restoreNow
    /// Drop the one-time notice.
    case clearNotice
}
