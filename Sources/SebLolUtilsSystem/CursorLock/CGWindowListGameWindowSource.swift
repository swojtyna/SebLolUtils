import AppKit
import CoreGraphics
import SebLolUtilsCore

/// `GameWindowSource` over the window server: `CGWindowListCopyWindowInfo` for the on-screen windows (PID, bounds,
/// layer, alpha only), `CGGetActiveDisplayList` + `CGDisplayBounds` for the displays (global top-left points, never
/// `NSScreen.main`), the game's PID from `NSWorkspace`. Called from the main-thread poll, never from the tap callback.
/// Display changes arrive as `NSApplication.didChangeScreenParametersNotification`.
public final class CGWindowListGameWindowSource: GameWindowSource {

    // MARK: - Properties

    public var onDisplaysChanged: (() -> Void)?
    private let workspace: NSWorkspace
    private var observer: (any NSObjectProtocol)?

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main,
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onDisplaysChanged?() }
        }
    }

    // MARK: - GameWindowSource

    public func gamePID() -> Int32? {
        workspace.runningApplications
            .first { $0.bundleIdentifier == KnownBundleIDs.gameClient && !$0.isTerminated }?
            .processIdentifier
    }

    public func windows() -> [WindowEntry] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        return list.compactMap(windowEntry(from:))
    }

    public func displays() -> [LockDisplay] {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else {
            return []
        }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &ids, &count) == .success else {
            return []
        }
        let names = screenNames()
        return ids.prefix(Int(count)).map { lockDisplay($0, name: names[$0]) }
    }
}

// MARK: - Private

private extension CGWindowListGameWindowSource {

    func lockDisplay(_ id: CGDirectDisplayID, name: String?) -> LockDisplay {
        let bounds = CGDisplayBounds(id)
        let pixelWidth = CGDisplayCopyDisplayMode(id).map { Double($0.pixelWidth) }
        let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue()
        return LockDisplay(
            id: uuid.flatMap { CFUUIDCreateString(nil, $0) as String? } ?? "display-\(id)",
            bounds: ScreenRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: bounds.height),
            scale: LockDisplay.scale(pixelWidth: pixelWidth, pointWidth: bounds.width),
            name: name ?? "Display \(id)",
        )
    }

    /// Display names for the menu only (`NSScreen` is used for nothing else).
    func screenNames() -> [CGDirectDisplayID: String] {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        return NSScreen.screens.reduce(into: [:]) { names, screen in
            if let number = screen.deviceDescription[key] as? NSNumber {
                names[number.uint32Value] = screen.localizedName
            }
        }
    }
}
