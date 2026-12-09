/// When the welcome window appears: once on the first launch ever, and every time the app is opened again while it
/// already runs (the icon may be hidden by macOS 26 or a menu bar manager, R2 F3b).
public enum WelcomePolicy {

    public static func shouldShow(_ trigger: WelcomeTrigger, hasSeenWelcome: Bool) -> Bool {
        switch trigger {
        case .launch:
            !hasSeenWelcome
        case .reopened:
            true
        }
    }
}
