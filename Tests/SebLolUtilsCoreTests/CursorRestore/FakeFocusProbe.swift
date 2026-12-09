import SebLolUtilsCore

/// The frontmost app and the pointer the test sets. Defaults: the game (pid 42) is frontmost, the pointer sits in the
/// middle of display A.
final class FakeFocusProbe: FocusProbe {

    var frontmost: Int32? = CursorRestoreFakes.gamePID
    var pointer: ScreenPoint? = ScreenPoint(x: 960, y: 540)

    func frontmostPID() -> Int32? {
        frontmost
    }

    func pointerLocation() -> ScreenPoint? {
        pointer
    }
}
