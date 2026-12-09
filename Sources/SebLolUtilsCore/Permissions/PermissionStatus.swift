public enum PermissionStatus: Equatable, Sendable {

    case granted
    /// Not granted yet, turned off, or an entry left over from an older build (System Settings shows it on, but macOS
    /// ties it to the old code signature).
    case denied
    /// Granted in System Settings, but this process can't use it yet: macOS applies it only after a relaunch.
    case needsRelaunch

    // MARK: - Lifecycle

    /// Accessibility for posting events (.ai/research/permissions.md). `postEventAccess` (the HID access check) is the
    /// live answer and decides yes or no. `canPostEvents` (`CGPreflightPostEventAccess`, also the key poster's own
    /// check) keeps its launch-time answer, so a live grant it doesn't see yet needs a relaunch. `isProcessTrusted`
    /// (`AXIsProcessTrusted`, cached until macOS posts `com.apple.accessibility.api`) only stands in while there is
    /// no entry for the live check to read.
    public init(postEventAccess: TCCAccess, isProcessTrusted: Bool, canPostEvents: Bool) {
        switch (postEventAccess, canPostEvents) {
        case (.denied, _):
            self = .denied
        case (_, true):
            self = .granted
        case (.granted, false):
            self = .needsRelaunch
        case (.unknown, false):
            self = isProcessTrusted ? .needsRelaunch : .denied
        }
    }

    /// Input Monitoring. `listenEventAccess` (the HID access check) is the live answer and decides; a listen-only event
    /// tap created after it reads granted receives events. `canListenEvents` (`CGPreflightListenEventAccess`) keeps its
    /// launch-time answer, so it only counts while there is no entry for the live check to read.
    public init(listenEventAccess: TCCAccess, canListenEvents: Bool) {
        switch listenEventAccess {
        case .granted:
            self = .granted
        case .denied:
            self = .denied
        case .unknown:
            self = canListenEvents ? .granted : .denied
        }
    }

    // MARK: - Public

    public var diagnosticName: String {
        switch self {
        case .granted:
            "granted"
        case .denied:
            "denied"
        case .needsRelaunch:
            "needs relaunch"
        }
    }
}
