import Foundation
import SebLolUtilsCore
import Testing

@Suite("Cursor Lock: game window selection")
struct GameWindowSelectionTests {

    private let main = LockDisplay(
        id: "A",
        bounds: ScreenRect(x: 0, y: 0, width: 1920, height: 1080),
        scale: 2,
        name: "",
    )
    private let left = LockDisplay(
        id: "B",
        bounds: ScreenRect(x: -2560, y: 0, width: 2560, height: 1440),
        scale: 1,
        name: "",
    )

    @Test("Other apps' windows and the game's tooltip are skipped; the big game window wins")
    func picksLargestGameWindow() {
        let entries = [
            WindowEntry(pid: 7, bounds: ScreenRect(x: 0, y: 0, width: 1920, height: 1080), layer: 0, alpha: 1),
            WindowEntry(pid: 42, bounds: ScreenRect(x: 10, y: 10, width: 100, height: 100), layer: 0, alpha: 1),
            WindowEntry(pid: 42, bounds: ScreenRect(x: 100, y: 100, width: 1280, height: 748), layer: 0, alpha: 1),
        ]

        let window = GameWindowSelection.select(entries: entries, gamePID: 42, displays: [main])

        #expect(window == DetectedWindow(frame: ScreenRect(x: 100, y: 100, width: 1280, height: 748), mode: .windowed))
    }

    @Test("An invisible game window (alpha 0) is no window")
    func transparentWindow() {
        let bounds = ScreenRect(x: 0, y: 0, width: 1280, height: 720)
        let entries = [WindowEntry(pid: 42, bounds: bounds, layer: 0, alpha: 0)]

        #expect(GameWindowSelection.select(entries: entries, gamePID: 42, displays: [main]) == nil)
    }

    @Test("No game PID: no window")
    func noPID() {
        let bounds = ScreenRect(x: 0, y: 0, width: 1280, height: 720)
        let entries = [WindowEntry(pid: 42, bounds: bounds, layer: 0, alpha: 1)]

        #expect(GameWindowSelection.select(entries: entries, gamePID: nil, displays: [main]) == nil)
    }

    @Test("A bare window exactly covering a display is display-sized; other bare windows are borderless")
    func modes() {
        let full = WindowEntry(pid: 42, bounds: left.bounds, layer: 1000, alpha: 1)
        let bare = WindowEntry(pid: 42, bounds: ScreenRect(x: 0, y: 0, width: 1280, height: 720), layer: 1000, alpha: 1)

        let fullMode = GameWindowSelection.select(entries: [full], gamePID: 42, displays: [main, left])?.mode
        let bareMode = GameWindowSelection.select(entries: [bare], gamePID: 42, displays: [main, left])?.mode

        #expect(fullMode == .displaySized)
        #expect(bareMode == .borderless)
    }

    @Test("A display left of the main one: global coordinates with a negative origin")
    func negativeOrigin() throws {
        let full = WindowEntry(pid: 42, bounds: left.bounds, layer: 1000, alpha: 1)
        let window = try #require(GameWindowSelection.select(entries: [full], gamePID: 42, displays: [main, left]))

        let clamp = try #require(LockGeometry.clamp(mode: window.mode, frame: window.frame, cornerRadius: 18))

        #expect(clamp.correction(for: ScreenPoint(x: 10, y: 500)) == ScreenPoint(x: -1, y: 500))
    }
}
