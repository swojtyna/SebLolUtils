import AppKit
import ApplicationServices
import CoreGraphics
import IOKit.hid
import SebLolUtilsCore

/// `PermissionService` over the public TCC APIs (.ai/research/permissions.md). Accessibility (Cursor Restore posts a
/// key press; macOS checks it as PostEvent and resolves that through the Accessibility list): `AXIsProcessTrusted` and
/// `IOHIDCheckAccess(kIOHIDRequestTypePostEvent)`, requested with the Accessibility prompt
/// (`AXIsProcessTrustedWithOptions`), like AltTab, Rectangle, Hammerspoon and Karabiner-Elements. Input Monitoring
/// (Cursor Lock's listen-only tap): `IOHIDCheckAccess(kIOHIDRequestTypeListenEvent)`, requested with
/// `CGRequestListenEventAccess`. macOS answers these reads once per process, so live reads come from a fresh process
/// (`FreshProcessPermissionReader`). Probes never prompt. Grants are bound to the code signature: an ad-hoc signed
/// rebuild is denied although System Settings still shows the old entry on, until the entry is removed and added again.
public final class TCCPermissionService: PermissionService {

    private let workspace: NSWorkspace
    private let liveReader: FreshProcessPermissionReader

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared, liveReader: FreshProcessPermissionReader = .init()) {
        self.workspace = workspace
        self.liveReader = liveReader
    }

    // MARK: - Public

    /// What the `PermissionProbe.commandLineFlag` copy prints: this process's reads, one line per permission.
    public static var checkOutput: String {
        Permission.allCases.map { read($0).line }.joined(separator: "\n")
    }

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

    public func probeInProcess(_ permission: Permission) -> PermissionProbe {
        Self.read(permission)
    }

    public func probeLive(_ completion: @escaping @MainActor ([PermissionProbe]) -> Void) {
        liveReader.read(completion)
    }

    public func request(_ permission: Permission) {
        switch permission {
        case .accessibility:
            _ = AXIsProcessTrustedWithOptions([Self.promptOption: true] as CFDictionary)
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

// MARK: - Private

private extension TCCPermissionService {

    /// The value of `kAXTrustedCheckOptionPrompt`, spelled out: the imported global is not concurrency-safe.
    static let promptOption = "AXTrustedCheckOptionPrompt"

    static func read(_ permission: Permission) -> PermissionProbe {
        switch permission {
        case .accessibility:
            .accessibility(
                isProcessTrusted: AXIsProcessTrusted(),
                postEventAccess: hidAccess(IOHIDCheckAccess(kIOHIDRequestTypePostEvent)),
            )
        case .inputMonitoring:
            .inputMonitoring(listenEventAccess: hidAccess(IOHIDCheckAccess(kIOHIDRequestTypeListenEvent)))
        }
    }
}
