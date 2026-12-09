import SebLolUtilsCore

/// Cursor whose position and button the test sets; warps move it and are recorded.
final class FakeCursorPosition: CursorPosition {

    var isLeftButtonDown = false
    var location: ScreenPoint?
    private(set) var warps: [ScreenPoint] = []

    func warp(to point: ScreenPoint) {
        warps.append(point)
        location = point
    }
}
