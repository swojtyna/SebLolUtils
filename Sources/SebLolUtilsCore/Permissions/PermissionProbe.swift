/// The raw answers of the macOS checks for one permission, read in one go (System adapter). Core turns them into a
/// `PermissionStatus` and prints them for diagnostics, so a bug report shows what macOS said, not only our verdict.
public enum PermissionProbe: Equatable, Sendable {

    /// the HID access check for posting events, `AXIsProcessTrusted()` and `CGPreflightPostEventAccess()`.
    case accessibility(postEventAccess: TCCAccess, isProcessTrusted: Bool, canPostEvents: Bool)
    /// the HID access check for listening to events and `CGPreflightListenEventAccess()`.
    case inputMonitoring(listenEventAccess: TCCAccess, canListenEvents: Bool)
}

// MARK: - Public

public extension PermissionProbe {

    var permission: Permission {
        switch self {
        case .accessibility:
            .accessibility
        case .inputMonitoring:
            .inputMonitoring
        }
    }

    var status: PermissionStatus {
        switch self {
        case let .accessibility(postEventAccess, isProcessTrusted, canPostEvents):
            PermissionStatus(
                postEventAccess: postEventAccess,
                isProcessTrusted: isProcessTrusted,
                canPostEvents: canPostEvents,
            )
        case let .inputMonitoring(listenEventAccess, canListenEvents):
            PermissionStatus(listenEventAccess: listenEventAccess, canListenEvents: canListenEvents)
        }
    }

    /// One diagnostics line: every raw API answer, then the verdict.
    var diagnosticLine: String {
        let checks = switch self {
        case let .accessibility(postEventAccess, isProcessTrusted, canPostEvents):
            "HIDCheckAccess(PostEvent)=\(postEventAccess.rawValue), AXIsProcessTrusted=\(isProcessTrusted), "
                + "CGPreflightPostEventAccess=\(canPostEvents)"
        case let .inputMonitoring(listenEventAccess, canListenEvents):
            "HIDCheckAccess(ListenEvent)=\(listenEventAccess.rawValue), "
                + "CGPreflightListenEventAccess=\(canListenEvents)"
        }
        return "\(permission.title): \(checks) -> \(status.diagnosticName)"
    }
}
