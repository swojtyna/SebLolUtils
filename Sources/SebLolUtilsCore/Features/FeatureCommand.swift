/// A menu command aimed at one feature (`MenuAction.feature(_:_:)`).
public enum FeatureCommand: Equatable, Sendable {

    /// Forget a failure and try again.
    case retry
    /// Give everything back now (and stay released until the match ends), or retry a pending restore.
    case restoreNow
    /// Drop the one-time notice.
    case clearNotice
    /// Flip one of the feature's own options, named by a key the feature defines (e.g. a submenu checkbox).
    case toggleOption(String)
}
