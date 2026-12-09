/// What Block System Shortcuts is doing, for the menu.
public enum SystemShortcutsStatus: Equatable, Sendable {

    /// Nothing turned off.
    case idle
    /// `count` hot keys turned off now.
    case active(count: Int)
    /// Some hot keys could not be turned off (or the journal could not be saved); the rest stay applied.
    case applyFailed(count: Int)
    /// Hot keys still off that should be given back; kept in the journal.
    case restorePending
}
