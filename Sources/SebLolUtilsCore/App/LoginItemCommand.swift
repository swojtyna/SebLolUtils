/// What to do with the login item so the real registration matches the user's wish.
public enum LoginItemCommand: Equatable, Sendable {

    case register
    case unregister

    // MARK: - Public

    /// Run on every launch: an ad-hoc signed update can drop or stale the registration (tech.md §5).
    /// `.requiresApproval` with the wish on is left alone: only the user can approve it in System Settings.
    public static func reconcile(wish: Bool, status: LoginItemStatus) -> Self? {
        switch (wish, status) {
        case (true, .notRegistered), (true, .notFound):
            .register
        case (false, .enabled), (false, .requiresApproval):
            .unregister
        case (true, .enabled), (true, .requiresApproval), (false, .notRegistered), (false, .notFound):
            nil
        }
    }

    /// A click on the Launch at Login item: turn it off when it is on, otherwise (also while waiting for approval)
    /// try to turn it on.
    public static func toggle(status: LoginItemStatus) -> Self {
        status == .enabled ? .unregister : .register
    }
}
