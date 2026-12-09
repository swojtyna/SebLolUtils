import CoreGraphics
@testable import SebLolUtilsSystem
import Testing

@Suite("Cursor Lock: which events the edge guard tap sees")
struct EdgeGuardTapMaskTests {

    @Test("Moves, the three drags and left-up; never keys, clicks down or scrolls")
    func mask() {
        let seen: [CGEventType] = [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged, .leftMouseUp]
        let unseen: [CGEventType] = [.keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown, .scrollWheel]

        let mask = CGEventEdgeGuardTap.mask

        #expect(seen.allSatisfy { mask & (CGEventMask(1) << CGEventMask($0.rawValue)) != 0 })
        #expect(unseen.allSatisfy { mask & (CGEventMask(1) << CGEventMask($0.rawValue)) == 0 })
        #expect(mask.nonzeroBitCount == seen.count)
    }
}
