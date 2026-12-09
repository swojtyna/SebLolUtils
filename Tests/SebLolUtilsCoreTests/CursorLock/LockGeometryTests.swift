import Foundation
import SebLolUtilsCore
import Testing

@Suite("Cursor Lock: geometry")
struct LockGeometryTests {

    private let square = LockClamp(rect: ScreenRect(x: 0, y: 0, width: 100, height: 100))
    private let rounded = LockClamp(rect: ScreenRect(x: 0, y: 0, width: 200, height: 200), cornerRadius: 18)

    @Test("A point inside needs no correction")
    func inside() {
        #expect(square.correction(for: ScreenPoint(x: 50, y: 50)) == nil)
    }

    @Test("A point past the right edge goes back to the edge")
    func rightEdge() {
        #expect(square.correction(for: ScreenPoint(x: 150, y: 50)) == ScreenPoint(x: 100, y: 50))
    }

    @Test("A point past a corner is clamped on both axes")
    func corner() {
        #expect(square.correction(for: ScreenPoint(x: -20, y: -30)) == ScreenPoint(x: 0, y: 0))
    }

    @Test("Outside a rounded corner's arc the point is projected onto the arc, in whole points")
    func outsideArc() {
        let corrected = rounded.correction(for: ScreenPoint(x: 1, y: 1))

        // centre (18, 18), radius 18, direction (-1, -1)/√2 → 18 − 12.73 = 5.27 → 5
        #expect(corrected == ScreenPoint(x: 5, y: 5))
    }

    @Test("Inside the corner square but inside the arc needs no correction")
    func insideArc() {
        #expect(rounded.correction(for: ScreenPoint(x: 8, y: 8)) == nil)
    }

    @Test("Windowed: the inferred title bar is cut off and the rect inset by 1 pt")
    func windowedTitleBar() {
        let frame = ScreenRect(x: 0, y: 0, width: 1280, height: 748)

        let clamp = LockGeometry.clamp(mode: .windowed, frame: frame, cornerRadius: 18)

        #expect(clamp?.rect == ScreenRect(x: 1, y: 29, width: 1278, height: 718))
        #expect(clamp?.topRadius == 0)
        #expect(clamp?.bottomRadius == 18)
    }

    @Test("Borderless: plain rect inset by 1 pt, no rounding")
    func borderless() {
        let frame = ScreenRect(x: 100, y: 50, width: 1280, height: 748)

        let clamp = LockGeometry.clamp(mode: .borderless, frame: frame, cornerRadius: 18)

        #expect(clamp == LockClamp(rect: ScreenRect(x: 101, y: 51, width: 1278, height: 746)))
    }

    @Test("A frame too small for the inset gives no clamp instead of a NaN area")
    func tinyFrame() {
        let frame = ScreenRect(x: 0, y: 0, width: 2, height: 2)

        let clamp = LockGeometry.clamp(mode: .borderless, frame: frame, cornerRadius: 0)

        #expect(clamp == nil)
    }

    @Test("Display-sized: the clamp is the whole display, up to its last point")
    func displaySized() {
        let display = ScreenRect(x: 1920, y: 0, width: 1920, height: 1080)

        let clamp = LockGeometry.clamp(mode: .displaySized, frame: display, cornerRadius: 18)

        #expect(clamp == LockClamp(rect: ScreenRect(x: 1920, y: 0, width: 1919, height: 1079)))
    }

    @Test("A press held outside the clamp defers engaging; once deferred only the release ends it")
    func deferEngage() {
        let outside = ScreenPoint(x: 150, y: 50)
        let inside = ScreenPoint(x: 50, y: 50)

        #expect(LockGeometry.shouldDefer(isDeferred: false, isButtonDown: true, cursor: outside, clamp: square))
        #expect(!LockGeometry.shouldDefer(isDeferred: false, isButtonDown: true, cursor: inside, clamp: square))
        #expect(LockGeometry.shouldDefer(isDeferred: true, isButtonDown: true, cursor: inside, clamp: square))
        #expect(!LockGeometry.shouldDefer(isDeferred: true, isButtonDown: false, cursor: outside, clamp: square))
    }
}
