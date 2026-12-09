import AppKit
import CoreGraphics
import SebLolUtilsCore

/// `FocusProbe` over public APIs that need no permission: `NSWorkspace.frontmostApplication`, the pointer location
/// of a source-less `CGEvent` (reading it creates no input and posts nothing), and this app's own menus from
/// `NSMenu.didBeginTracking` / `didEndTracking`. A flag, not a counter, so an unpaired notification can never leave it
/// stuck "open"; an open menu's window is also caught by the window-list overlay check.
public final class WorkspaceFocusProbe: FocusProbe {

    public let ownPID = ProcessInfo.processInfo.processIdentifier

    private let workspace: NSWorkspace
    private var isMenuTracking = false
    private var observers: [any NSObjectProtocol] = []

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
        observe(NSMenu.didBeginTrackingNotification) { $0.isMenuTracking = true }
        observe(NSMenu.didEndTrackingNotification) { $0.isMenuTracking = false }
    }

    // MARK: - FocusProbe

    public func frontmostPID() -> Int32? {
        workspace.frontmostApplication?.processIdentifier
    }

    public func pointerLocation() -> ScreenPoint? {
        CGEvent(source: nil).map { ScreenPoint(x: $0.location.x, y: $0.location.y) }
    }

    public func isOwnMenuOpen() -> Bool {
        isMenuTracking
    }
}

// MARK: - Private

private extension WorkspaceFocusProbe {

    func observe(_ name: Notification.Name, update: @escaping @MainActor (WorkspaceFocusProbe) -> Void) {
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                if let self {
                    update(self)
                }
            }
        })
    }
}
