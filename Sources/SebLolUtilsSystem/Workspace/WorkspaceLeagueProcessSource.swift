import AppKit
import CoreGraphics
import SebLolUtilsCore

/// `LeagueProcessSource` from `NSWorkspace` (public process metadata) and `CGWindowListCopyWindowInfo` with
/// `.optionOnScreenOnly` (pid, bounds, layer, alpha; never window names, so no Screen Recording permission).
public final class WorkspaceLeagueProcessSource: LeagueProcessSource {

    private let workspace: NSWorkspace

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
    }

    // MARK: - LeagueProcessSource

    public func runningApps() -> [RunningApp] {
        workspace.runningApplications.map(Self.runningApp)
    }

    public func frontmostApp() -> RunningApp? {
        workspace.frontmostApplication.map(Self.runningApp)
    }

    public func onScreenWindows() -> [WindowEntry] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        return list.compactMap(windowEntry(from:))
    }

    // MARK: - Public

    public static func runningApp(_ app: NSRunningApplication) -> RunningApp {
        RunningApp(pid: app.processIdentifier, bundleID: app.bundleIdentifier, isTerminated: app.isTerminated)
    }
}
