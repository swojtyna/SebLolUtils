import SebLolUtilsCore
import Testing

@Suite("Cursor Restore: telling the macOS arrow from the League cursor")
struct ArrowMatcherTests {

    private let arrow = FakeCursorProbe.arrow

    @Test("The arrow itself matches")
    func exactArrow() {
        #expect(ArrowMatcher.isArrow(arrow, arrow: arrow))
    }

    @Test("An arrow enlarged by the Pointer size setting still matches")
    func scaledArrow() {
        let large = CursorShape(width: 56, height: 80, hotSpotX: 10, hotSpotY: 10)

        #expect(ArrowMatcher.isArrow(large, arrow: arrow))
    }

    @Test("The League sprite is not the arrow")
    func leagueSprite() {
        #expect(!ArrowMatcher.isArrow(FakeCursorProbe.league, arrow: arrow))
    }

    @Test(
        "Other system cursors are not the arrow",
        arguments: [
            CursorShape(width: 9, height: 18, hotSpotX: 4, hotSpotY: 9), // I-beam as macOS 26 reports it
            CursorShape(width: 32, height: 32, hotSpotX: 13, hotSpotY: 8), // pointing hand
            CursorShape(width: 28, height: 40, hotSpotX: 14, hotSpotY: 20), // arrow-sized, centered hot spot
        ],
    )
    func otherCursors(shape: CursorShape) {
        #expect(!ArrowMatcher.isArrow(shape, arrow: arrow))
    }

    @Test("An empty image is never the arrow")
    func emptyImage() {
        #expect(!ArrowMatcher.isArrow(CursorShape(width: 0, height: 0, hotSpotX: 0, hotSpotY: 0), arrow: arrow))
    }
}
