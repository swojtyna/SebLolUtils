/// Why the welcome window might be shown.
public enum WelcomeTrigger: Equatable, Sendable {

    /// This process started (first launch, a later launch, launch at login).
    case launch
    /// The user opened the app again while it was already running: the second copy asked this one and quit. Usually
    /// means the menu bar icon is hidden.
    case reopened
}
