import SebLolUtilsCore
import Testing

/// Shapes from a real window list (anonymised pids), plus the overlays that must still block a press.
@Suite("Cursor Restore: which on-screen windows count as an overlay")
struct OverlayCheckTests {

    nonisolated struct Row: CustomTestStringConvertible, Sendable {

        let name: String
        let window: WindowEntry
        let expected: Bool

        var testDescription: String {
            name
        }
    }

    nonisolated private static let display = LockDisplay(
        id: "A",
        bounds: ScreenRect(x: 0, y: 0, width: 1920, height: 1080),
        scale: 2,
        name: "A",
    )
    nonisolated private static let windowed = WindowEntry(
        pid: 42,
        bounds: ScreenRect(x: 0, y: 100, width: 1280, height: 720),
        layer: 0,
        alpha: 1,
    )

    nonisolated private static func row(
        _ name: String,
        pid: Int32 = 88,
        _ bounds: ScreenRect,
        layer: Int,
        alpha: Double = 1,
        _ expected: Bool,
    ) -> Row {
        Row(name: name, window: WindowEntry(pid: pid, bounds: bounds, layer: layer, alpha: alpha), expected: expected)
    }

    nonisolated private static func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> ScreenRect {
        ScreenRect(x: x, y: y, width: width, height: height)
    }

    nonisolated static let rows = [
        row("menu bar (Window Server, 24)", pid: 300, rect(0, 0, 1920, 30), layer: 24, false),
        row("Control Center status item (25)", pid: 301, rect(1296, 0, 40, 30), layer: 25, false),
        row("wide status item (25)", pid: 301, rect(1799, 0, 121, 30), layer: 25, false),
        row("this app's status item (25)", pid: 7, rect(1250, 0, 30, 30), layer: 25, false),
        row("notched menu bar 38 pt (24)", pid: 300, rect(0, 0, 1920, 38), layer: 24, false),
        row("auto-hidden Dock off the display (20)", pid: 302, rect(400, 1080, 1000, 80), layer: 20, false),
        row("Dock beside a windowed game (20)", pid: 302, rect(1400, 900, 500, 80), layer: 20, false),
        row("Dock over the game window (20)", pid: 302, rect(100, 760, 1000, 80), layer: 20, true),
        row("transparent container (30)", pid: 303, rect(0, 0, 1920, 1080), layer: 30, alpha: 0, false),
        row("empty-bounds container (30)", pid: 303, rect(0, 0, 0, 0), layer: 30, false),
        row("Spotlight panel (8)", rect(660, 200, 600, 60), layer: 8, true),
        row("Raycast / Alfred panel (101)", rect(660, 200, 750, 470), layer: 101, true),
        row("1Password Quick Access (3)", rect(660, 200, 680, 400), layer: 3, true),
        row("visible notification banner (23)", pid: 304, rect(1550, 40, 360, 80), layer: 23, true),
        row("this app's open menu (101)", pid: 7, rect(1250, 30, 260, 400), layer: 101, true),
        row("this app's window at the normal level (0)", pid: 7, rect(600, 300, 500, 400), layer: 0, true),
        row("status item stretching below the strip (25)", rect(1500, 0, 300, 300), layer: 25, true),
        row("another app's normal window (0)", rect(600, 300, 500, 400), layer: 0, false),
    ]

    @Test("Permanent system UI is ignored, real overlays block", arguments: rows)
    func classify(row: Row) {
        #expect(OverlayCheck.hasOverlay(
            on: Self.display,
            windows: [row.window, Self.windowed],
            gamePID: 42,
            ownPID: 7,
        ) == row.expected)
    }

    @Test("The menu bar and status items seen together on a real Mac: a fullscreen game still gets the press")
    func realMenuBarSnapshot() {
        let fullscreen = WindowEntry(pid: 42, bounds: Self.display.bounds, layer: 0, alpha: 1)
        let items = stride(from: 1296.0, to: 1800, by: 42).map {
            WindowEntry(pid: 301, bounds: ScreenRect(x: $0, y: 0, width: 40, height: 30), layer: 25, alpha: 1)
        }
        let menuBar = WindowEntry(pid: 300, bounds: Self.rect(0, 0, 1920, 30), layer: 24, alpha: 1)
        let windows = [menuBar] + items + [fullscreen]

        #expect(!OverlayCheck.hasOverlay(on: Self.display, windows: windows, gamePID: 42, ownPID: 7))
    }
}
