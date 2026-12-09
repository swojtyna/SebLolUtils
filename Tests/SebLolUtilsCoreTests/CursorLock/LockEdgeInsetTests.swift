import SebLolUtilsCore
import Testing

@Suite("Cursor Lock: edge inset (ADR-023)")
struct LockEdgeInsetTests {

    private let displayA = CursorLockFixture.displayA
    private let displayB = CursorLockFixture.displayB

    @Test("Whole display next to another: 2 pt off the top and the shared right edge; free edges stay")
    func sharedEdge() throws {
        let clamp = try #require(LockGeometry.wholeArea(displayA.bounds))

        let inset = LockEdgeInset.apply(to: clamp, on: displayA, displays: [displayA, displayB])

        #expect(inset.rect == ScreenRect(x: 0, y: 2, width: 1917, height: 1077))
    }

    @Test("Display on the right of the main one: its shared edge is the left one")
    func sharedLeftEdge() throws {
        let clamp = try #require(LockGeometry.wholeArea(displayB.bounds))

        let inset = LockEdgeInset.apply(to: clamp, on: displayB, displays: [displayA, displayB])

        #expect(inset.rect == ScreenRect(x: 1922, y: 2, width: 1917, height: 1077))
    }

    @Test("Single display: only the top edge")
    func singleDisplay() throws {
        let clamp = try #require(LockGeometry.wholeArea(displayA.bounds))

        let inset = LockEdgeInset.apply(to: clamp, on: displayA, displays: [displayA])

        #expect(inset.rect == ScreenRect(x: 0, y: 2, width: 1919, height: 1077))
    }

    @Test("An area away from the display edges is left alone, corner rounding included")
    func awayFromEdges() {
        let rect = ScreenRect(x: 101, y: 129, width: 1278, height: 690)
        let clamp = LockClamp(rect: rect, titleBar: 28, cornerRadius: 18)

        let inset = LockEdgeInset.apply(to: clamp, on: displayA, displays: [displayA, displayB])

        #expect(inset == clamp)
    }
}
