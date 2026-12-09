import SebLolUtilsCore
import Testing

@Suite("Cursor Restore: presses only into the game, under the pointer")
@MainActor
struct CursorRestorePlacementTests {

    private let match = CursorRestoreFakes.match

    // R2 P1: the arrow on the revealed menu bar is the right cursor there, not the bug.
    @Test("Pointer parked on the menu bar again and again: no press, no failure, keeps watching")
    func menuBarIsNotTheBug() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.poll(FakeCursorProbe.league)

        fakes.focus.pointer = ScreenPoint(x: 960, y: 5)
        for _ in 0..<4 {
            fakes.poll(FakeCursorProbe.arrow)
            fakes.poll(FakeCursorProbe.arrow, after: 5)
        }

        #expect(fakes.keys.presses == 0)
        #expect(fakes.timer.isRunning)
        #expect(sut.diagnostics().joined().contains("failures=0"))
        #expect(sut.diagnostics().joined().contains("outsidePolls=8"))
    }

    @Test("Pointer on another display or over another app's window: no press")
    func elsewhereIsNotTheBug() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.poll(FakeCursorProbe.league)

        fakes.focus.pointer = ScreenPoint(x: 2500, y: 500)
        fakes.poll(FakeCursorProbe.arrow)
        fakes.poll(FakeCursorProbe.arrow)
        fakes.focus.pointer = ScreenPoint(x: 960, y: 540)
        fakes.windows.entries = [Self.otherWindow, CursorRestoreFakes.gameWindow]
        fakes.poll(FakeCursorProbe.arrow, after: 1)
        fakes.poll(FakeCursorProbe.arrow)

        #expect(fakes.keys.presses == 0)
    }

    @Test("A poll outside resets the arrow count: back inside, two more arrow polls are needed")
    func outsideResetsArrowPolls() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.poll(FakeCursorProbe.league)
        fakes.poll(FakeCursorProbe.arrow)

        fakes.focus.pointer = ScreenPoint(x: 960, y: 5)
        fakes.poll(FakeCursorProbe.arrow)
        fakes.focus.pointer = ScreenPoint(x: 960, y: 540)
        fakes.poll(FakeCursorProbe.arrow)
        let afterOne = fakes.keys.presses
        fakes.poll(FakeCursorProbe.arrow)

        #expect(afterOne == 0)
        #expect(fakes.keys.presses == 1)
    }

    // R2 S-M1: a non-activating overlay (Spotlight, Raycast, 1Password) leaves the game frontmost.
    @Test("An overlay opens under the pointer after the last window read: checked live, no press")
    func overlayCheckedLiveBeforePress() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.poll(FakeCursorProbe.league)

        fakes.windows.entries = [Self.overlay, CursorRestoreFakes.gameWindow]
        fakes.poll(FakeCursorProbe.arrow)
        fakes.poll(FakeCursorProbe.arrow)

        #expect(fakes.keys.presses == 0)
        #expect(sut.diagnostics().joined().contains("focusWaits=1"))
    }

    // R2 P5: the last reconcile still says frontmost, but another app is already active.
    @Test("Another app became frontmost before the workspace told us: no press")
    func frontmostCheckedLive() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.focus.frontmost = 77

        fakes.flip()

        #expect(fakes.keys.presses == 0)
    }

    @Test("The window list is read at most once a second while polling, plus once right before a press")
    func windowListCached() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        for _ in 0..<6 {
            fakes.poll(FakeCursorProbe.league)
        }
        let polling = fakes.windows.windowReads
        fakes.poll(FakeCursorProbe.arrow)
        fakes.poll(FakeCursorProbe.arrow)

        #expect(polling == 2)
        #expect(fakes.keys.presses == 1)
        #expect(fakes.windows.windowReads == polling + 1)
    }
}

// MARK: - Private

private extension CursorRestorePlacementTests {

    static let otherWindow = WindowEntry(
        pid: 77,
        bounds: ScreenRect(x: 800, y: 400, width: 400, height: 300),
        layer: 0,
        alpha: 1,
    )
    static let overlay = WindowEntry(
        pid: 88,
        bounds: ScreenRect(x: 660, y: 300, width: 600, height: 400),
        layer: 8,
        alpha: 1,
    )

    func makeSUT(_ fakes: CursorRestoreFakes) -> CursorRestoreFeature {
        CursorRestoreFeature(environment: fakes.environment)
    }
}
