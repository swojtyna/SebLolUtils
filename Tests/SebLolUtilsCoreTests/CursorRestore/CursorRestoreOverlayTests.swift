import SebLolUtilsCore
import Testing

/// R2V: a non-activating overlay or this app's menu leaves the game frontmost and may hold the keyboard even when it
/// is not under the pointer; the press waits while one is on the game's display.
@Suite("Cursor Restore: no press while an overlay or this app's menu is open")
@MainActor
struct CursorRestoreOverlayTests {

    @Test("Spotlight-like overlay away from the pointer on the game's display: no press")
    func overlayAwayFromPointer() {
        let fakes = flipped(with: [Self.spotlight, CursorRestoreFakes.gameWindow])

        #expect(fakes.keys.presses == 0)
    }

    @Test("This app's menu is open (tracking reported): no press")
    func ownMenuOpen() {
        let fakes = CursorRestoreFakes()
        let sut = CursorRestoreFeature(environment: fakes.environment)
        sut.launch(CursorRestoreFakes.match)
        fakes.focus.isMenuOpen = true

        fakes.flip()

        #expect(fakes.keys.presses == 0)
        #expect(sut.diagnostics().joined().contains("focusWaits=1"))
    }

    @Test("A window of this app on the game's display, even at the normal level: no press")
    func ownWindow() {
        let own = WindowEntry(pid: FakeFocusProbe.appPID, bounds: Self.panel, layer: 0, alpha: 1)

        #expect(flipped(with: [own, CursorRestoreFakes.gameWindow]).keys.presses == 0)
    }

    @Test("Menu bar items, an overlay on the other display, a hidden Dock off screen, a transparent window: press")
    func harmlessWindowsStillPress() {
        let statusItem = Self.window(pid: 99, ScreenRect(x: 1500, y: 0, width: 30, height: 24), layer: 25)
        let otherDisplay = Self.window(pid: 88, ScreenRect(x: 2500, y: 200, width: 600, height: 60), layer: 8)
        let hiddenDock = Self.window(pid: 66, ScreenRect(x: 400, y: 1080, width: 1000, height: 80), layer: 20)
        let transparent = WindowEntry(pid: 55, bounds: Self.panel, layer: 3, alpha: 0)
        let windows = [statusItem, otherDisplay, hiddenDock, transparent, CursorRestoreFakes.gameWindow]

        #expect(flipped(with: windows).keys.presses == 1)
    }

    // MARK: - Helpers

    private static let panel = ScreenRect(x: 660, y: 200, width: 600, height: 60)
    private static let spotlight = WindowEntry(pid: 88, bounds: panel, layer: 8, alpha: 1)

    private static func window(pid: Int32, _ bounds: ScreenRect, layer: Int) -> WindowEntry {
        WindowEntry(pid: pid, bounds: bounds, layer: layer, alpha: 1)
    }

    /// Pointer over the game away from `panel`, `windows` on screen, then the flip that would press.
    private func flipped(with windows: [WindowEntry]) -> CursorRestoreFakes {
        let fakes = CursorRestoreFakes()
        let sut = CursorRestoreFeature(environment: fakes.environment)
        sut.launch(CursorRestoreFakes.match)
        fakes.windows.entries = windows
        fakes.focus.pointer = ScreenPoint(x: 100, y: 1000)
        fakes.flip()
        withExtendedLifetime(sut) {}
        return fakes
    }
}
