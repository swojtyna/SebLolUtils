import AppKit
import ApplicationServices
import CoreGraphics
import IOKit.hid
import SebLolUtilsCore

/// `PermissionService` over the public TCC APIs (.ai/research/permissions.md). Each probe reads every check macOS
/// offers for the permission; Core decides (`PermissionProbe.status`). Accessibility (Cursor Restore posts a key
/// press; macOS lists that grant under Accessibility): `IOHIDCheckAccess(kIOHIDRequestTypePostEvent)`, which asks
/// macOS each time, plus `AXIsProcessTrusted` and `CGPreflightPostEventAccess`, which keep a per-process answer.
/// Requested with `CGRequestPostEventAccess`. Input Monitoring: `IOHIDCheckAccess(kIOHIDRequestTypeListenEvent)`
/// plus `CGPreflightListenEventAccess`; requested with `CGRequestListenEventAccess`. Probes never prompt.
/// Grants are bound to the code signature: an ad-hoc signed update loses them although System Settings still shows
/// the old entry on; the menu then offers remove-and-add (`PermissionMonitor.staleHints`).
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

    /// `IOHIDAccessType` as Core's `TCCAccess`; any value macOS adds later reads as no entry.
    public static func hidAccess(_ type: IOHIDAccessType) -> TCCAccess {
        switch type {
        case kIOHIDAccessTypeGranted:
            .granted
        case kIOHIDAccessTypeDenied:
            .denied
        default:
            .unknown
        }
    }

    // MARK: - PermissionService

    public func probe(_ permission: Permission) -> PermissionProbe {
        switch permission {
        case .accessibility:
            .accessibility(
                postEventAccess: Self.hidAccess(IOHIDCheckAccess(kIOHIDRequestTypePostEvent)),
                isProcessTrusted: AXIsProcessTrusted(),
                canPostEvents: CGPreflightPostEventAccess(),
            )
        case .inputMonitoring:
            .inputMonitoring(
                listenEventAccess: Self.hidAccess(IOHIDCheckAccess(kIOHIDRequestTypeListenEvent)),
                canListenEvents: CGPreflightListenEventAccess(),
            )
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
