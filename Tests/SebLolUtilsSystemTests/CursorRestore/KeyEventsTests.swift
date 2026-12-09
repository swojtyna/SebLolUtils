import CoreGraphics
@testable import SebLolUtilsSystem
import Testing

@Suite("Cursor Restore: the key events it would post")
struct KeyEventsTests {

    @Test("Exactly one key-down and one key-up of the A key position, no modifiers (built, never posted)")
    func keyAPositionNoModifiers() throws {
        let events = try #require(CGEventKeyPoster.keyEvents(source: nil))

        #expect(events.map(\.type) == [.keyDown, .keyUp])
        #expect(events.allSatisfy { $0.getIntegerValueField(.keyboardEventKeycode) == 0 })
        #expect(events.allSatisfy { $0.flags.isEmpty })
    }
}
