import SebLolUtilsCore

/// The frontmost app and the pointer the test sets. Defaults: the game (pid 42) is frontmost, the pointer sits in the
/// middle of display A, no menu of this app (pid 7) is open.
final class FakeFocusProbe: FocusProbe {

    static let appPID: Int32 = 7

    let ownPID = FakeFocusProbe.appPID
    var isMenuOpen = false

    var frontmost: Int32? = CursorRestoreFakes.gamePID
    var pointer: ScreenPoint? = ScreenPoint(x: 960, y: 540)

    func frontmostPID() -> Int32? {
        frontmost
    }

    func pointerLocation() -> ScreenPoint? {
        pointer
    }

    func isOwnMenuOpen() -> Bool {
        isMenuOpen
    }
}
