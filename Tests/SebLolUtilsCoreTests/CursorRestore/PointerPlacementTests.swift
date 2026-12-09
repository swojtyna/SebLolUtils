import SebLolUtilsCore
import Testing

@Suite("Cursor Restore: is the pointer over the game window")
struct PointerPlacementTests {

    nonisolated struct Row: CustomTestStringConvertible, Sendable {

        let name: String
        let point: ScreenPoint
        let windows: [WindowEntry]
        let expected: Bool

        var testDescription: String {
            name
        }
    }

    nonisolated private static let displayA = LockDisplay(
        id: "A",
        bounds: ScreenRect(x: 0, y: 0, width: 1920, height: 1080),
        scale: 2,
        name: "A",
    )
    nonisolated private static let displayB = LockDisplay(
        id: "B",
        bounds: ScreenRect(x: 1920, y: 0, width: 1920, height: 1080),
        scale: 2,
        name: "B",
    )
    nonisolated private static let game = WindowEntry(
        pid: 42,
        bounds: ScreenRect(x: 100, y: 100, width: 1280, height: 720),
        layer: 0,
        alpha: 1,
    )
    nonisolated private static let fullscreen = WindowEntry(pid: 42, bounds: displayA.bounds, layer: 0, alpha: 1)
    nonisolated private static let menu = WindowEntry(
        pid: 7,
        bounds: ScreenRect(x: 500, y: 300, width: 200, height: 300),
        layer: 101,
        alpha: 1,
    )
    nonisolated private static let invisible = WindowEntry(pid: 9, bounds: displayA.bounds, layer: 30, alpha: 0)

    nonisolated private static func row(
        _ name: String,
        _ x: Double,
        _ y: Double,
        _ windows: [WindowEntry],
        _ expected: Bool,
    ) -> Row {
        Row(name: name, point: ScreenPoint(x: x, y: y), windows: windows, expected: expected)
    }

    nonisolated static let rows = [
        row("inside the game window", 600, 400, [game], true),
        row("desktop beside the window", 50, 400, [game], false),
        row("another app's window in front", 600, 400, [menu, game], false),
        row("a fully transparent window in front", 600, 400, [invisible, game], true),
        row("menu bar reveal zone in fullscreen", 600, 10, [fullscreen], false),
        row("just below the menu bar zone", 600, 41, [fullscreen], true),
        row("on another display", 2500, 400, [fullscreen], false),
        row("off every display", -50, 400, [fullscreen], false),
    ]

    @Test("Only the game's own window, frontmost at the point, below the menu bar zone, counts", arguments: rows)
    func placement(row: Row) {
        #expect(PointerPlacement.isOverGame(
            row.point,
            windows: row.windows,
            gamePID: 42,
            displays: [Self.displayA, Self.displayB],
        ) == row.expected)
    }

    @Test("No game process: never over the game")
    func noGame() {
        #expect(!PointerPlacement.isOverGame(
            ScreenPoint(x: 600, y: 400),
            windows: [Self.game],
            gamePID: nil,
            displays: [Self.displayA],
        ))
    }
}
