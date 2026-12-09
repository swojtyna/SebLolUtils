public enum PermissionStatus: Equatable, Sendable {

    case granted
    /// Not granted yet, or turned off by the user.
    case denied
    /// Granted in System Settings, but this process can't use it yet: macOS applies it only after a relaunch.
    case needsRelaunch

    // MARK: - Lifecycle

    /// Accessibility for posting events. `isProcessTrusted` (`AXIsProcessTrusted`) follows System Settings live;
    /// `canPostEvents` (`CGPreflightPostEventAccess`) may keep its launch-time answer, so a grant made while the app
    /// runs reads trusted but not yet postable: only a relaunch finishes it.
    public init(isProcessTrusted: Bool, canPostEvents: Bool) {
        switch (isProcessTrusted, canPostEvents) {
        case (_, true):
            self = .granted
        case (true, false):
            self = .needsRelaunch
        case (false, false):
            self = .denied
        }
    }
}
