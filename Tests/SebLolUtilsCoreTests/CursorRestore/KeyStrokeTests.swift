import SebLolUtilsCore
import Testing

@Suite("Cursor Restore: the key stroke it posts")
struct KeyStrokeTests {

    @Test("Exactly one key-down and one key-up of the A key position, no modifiers")
    func pressAIsOneUnmodifiedAPress() {
        let stroke = KeyStroke.pressA

        #expect(stroke.keyCode == 0x00)
        #expect(stroke.phases == [true, false])
        #expect(stroke.flags == 0)
    }
}
