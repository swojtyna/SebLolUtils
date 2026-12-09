/// What Block System Shortcuts is doing, for the menu.
public enum SystemShortcutsStatus: Equatable, Sendable {

    /// Nothing turned off.
    case idle
    /// `count` hot keys turned off now.
    case active(count: Int)
    /// Some hot keys could not be turned off (or the journal could not be saved); the rest stay applied.
    case applyFailed(count: Int)
    /// Something kept turning `count` hot keys back on (more than 3 times in 60 s): they are left on until the match
    /// ends or Try Again; the rest stay applied.
    case conflict(count: Int)
    /// Hot keys still off that should be given back; kept in the journal.
    case restorePending
}
