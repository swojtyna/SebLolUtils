import AppKit
import CoreGraphics
import SebLolUtilsCore

/// `PermissionService` over the public TCC APIs: `CGPreflightPostEventAccess` / `CGRequestPostEventAccess` for
/// Accessibility (the only feature needing it, Cursor Restore, posts a key press; macOS lists that grant under
/// Accessibility, so status and the post call can never disagree) and `CGPreflightListenEventAccess` /
/// `CGRequestListenEventAccess` for Input Monitoring. Status reads never prompt.
/// Grants are bound to the code signature: an ad-hoc signed update loses them, and the menu shows the warning again.
public final class TCCPermissionService: PermissionService {

    private let workspace: NSWorkspace

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
    }

    // MARK: - Public

    /// Deep link into System Settings → Privacy & Security for `permission`.
    public static func settingsURL(for permission: Permission) -> URL? {
        let anchor = switch permission {
        case .accessibility:
            "Privacy_Accessibility"
        case .inputMonitoring:
            "Privacy_ListenEvent"
        }
        return URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)")
    }

    // MARK: - PermissionService

    public func status(_ permission: Permission) -> PermissionStatus {
        let isGranted = switch permission {
        case .accessibility:
            CGPreflightPostEventAccess()
        case .inputMonitoring:
            CGPreflightListenEventAccess()
        }
        return isGranted ? .granted : .denied
    }

    public func request(_ permission: Permission) {
        switch permission {
        case .accessibility:
            _ = CGRequestPostEventAccess()
        case .inputMonitoring:
            _ = CGRequestListenEventAccess()
        }
    }

    public func openSettings(_ permission: Permission) {
        guard let url = Self.settingsURL(for: permission) else {
            return
        }
        workspace.open(url)
    }
}
