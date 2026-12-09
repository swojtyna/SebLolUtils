import SebLolUtilsCore
import Testing

@Suite("Cursor Lock: display scale")
struct LockDisplayScaleTests {

    @Test("Pixels per point from the display mode's pixel width")
    func retina() {
        #expect(LockDisplay.scale(pixelWidth: 3024, pointWidth: 1512) == 2)
        #expect(LockDisplay.scale(pixelWidth: 1920, pointWidth: 1920) == 1)
    }

    @Test("No display mode or an empty display: 1")
    func fallback() {
        #expect(LockDisplay.scale(pixelWidth: nil, pointWidth: 1512) == 1)
        #expect(LockDisplay.scale(pixelWidth: 3024, pointWidth: 0) == 1)
    }
}
