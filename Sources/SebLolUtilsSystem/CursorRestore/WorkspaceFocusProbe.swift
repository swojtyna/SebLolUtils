import AppKit
import CoreGraphics
import SebLolUtilsCore

/// `FocusProbe` over public APIs that need no permission: `NSWorkspace.frontmostApplication` and the pointer location
/// of a source-less `CGEvent` (reading it creates no input and posts nothing).
public final class WorkspaceFocusProbe: FocusProbe {

    private let workspace: NSWorkspace

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
    }

    // MARK: - FocusProbe

    public func frontmostPID() -> Int32? {
        workspace.frontmostApplication?.processIdentifier
    }

    public func pointerLocation() -> ScreenPoint? {
        CGEvent(source: nil).map { ScreenPoint(x: $0.location.x, y: $0.location.y) }
    }
}
