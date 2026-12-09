import SebLolUtilsCore
import Testing

@Suite("Cursor Restore: pressing A after the League cursor turns into the arrow")
@MainActor
struct CursorRestoreDetectionTests {

    private let match = CursorRestoreFakes.match

    @Test("League cursor, then the arrow for two polls: exactly one press")
    func flipPressesOnce() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        fakes.flip()
        fakes.poll(FakeCursorProbe.arrow)

        #expect(fakes.keys.presses == 1)
    }

    @Test("One stray arrow poll between League cursors: no press")
    func singleArrowFrameIgnored() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        fakes.poll(FakeCursorProbe.league)
        fakes.poll(FakeCursorProbe.arrow)
        fakes.poll(FakeCursorProbe.league)

        #expect(fakes.keys.presses == 0)
    }

    @Test("The arrow from the start, League cursor never seen: no press")
    func arrowWithoutTransition() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        for _ in 0..<10 {
            fakes.poll(FakeCursorProbe.arrow)
        }

        #expect(fakes.keys.presses == 0)
    }

    @Test("League cursor all match long: no press")
    func gameCursorOnly() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        for _ in 0..<10 {
            fakes.poll(FakeCursorProbe.league)
        }

        #expect(fakes.keys.presses == 0)
    }

    @Test("macOS reports no cursor: nothing happens")
    func unknownCursor() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        fakes.poll(FakeCursorProbe.league)
        fakes.poll(nil)
        fakes.poll(nil)

        #expect(fakes.keys.presses == 0)
    }

    @Test("A mouse button is held: waits, then presses once it is released")
    func waitsForButtonRelease() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)
        fakes.buttons.isAnyButtonDown = true

        fakes.flip()
        fakes.poll(FakeCursorProbe.arrow)
        let whileHeld = fakes.keys.presses
        fakes.buttons.isAnyButtonDown = false
        fakes.poll(FakeCursorProbe.arrow)

        #expect(whileHeld == 0)
        #expect(fakes.keys.presses == 1)
        #expect(sut.diagnostics().joined().contains("heldButtonWaits=2"))
    }

    @Test("The League cursor comes back after the press: counted as restored")
    func success() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        fakes.flip()
        fakes.poll(FakeCursorProbe.league)

        #expect(sut.diagnostics().joined().contains("flips=1 presses=1 restored=1 failures=0"))
        #expect(fakes.logger.entries.map(\.level) == [.info])
    }

    @Test("Diagnostics hold counts only")
    func diagnosticsCountsOnly() {
        let fakes = CursorRestoreFakes()
        let sut = makeSUT(fakes)
        sut.launch(match)

        #expect(sut.diagnostics() == [
            "Cursor Restore: enabled=true status=watching flips=0 presses=0 restored=0 failures=0",
            "Cursor Restore: postFailures=0 heldButtonWaits=0 cooldownWaits=0 outsidePolls=0 focusWaits=0",
        ])
    }
}

// MARK: - Private

private extension CursorRestoreDetectionTests {

    func makeSUT(_ fakes: CursorRestoreFakes) -> CursorRestoreFeature {
        CursorRestoreFeature(environment: fakes.environment)
    }
}
