import AppKit
import ApplicationServices
import CoreGraphics
import SebLolUtilsCore

/// `PermissionService` over the public TCC APIs. Accessibility (Cursor Restore posts a key press; macOS lists that
/// grant under Accessibility): `AXIsProcessTrusted`, which follows System Settings live, combined with
/// `CGPreflightPostEventAccess`, the check the key poster uses, which may keep its launch-time answer; trusted but not
/// yet postable reads `.needsRelaunch` (`PermissionStatus(isProcessTrusted:canPostEvents:)`), so the menu offers a
/// relaunch instead of a stale "Allow" row. Requested with `CGRequestPostEventAccess`. Input Monitoring:
/// `CGPreflightListenEventAccess` / `CGRequestListenEventAccess`. Status reads never prompt.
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
        switch permission {
        case .accessibility:
            PermissionStatus(isProcessTrusted: AXIsProcessTrusted(), canPostEvents: CGPreflightPostEventAccess())
        case .inputMonitoring:
            CGPreflightListenEventAccess() ? .granted : .denied
        }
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
