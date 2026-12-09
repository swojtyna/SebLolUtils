import SebLolUtilsCore

/// Window list and displays the test sets directly.
final class FakeGameWindowSource: GameWindowSource {

    var onDisplaysChanged: (() -> Void)?
    var pid: Int32? = 42
    var entries: [WindowEntry] = []
    var screens: [LockDisplay] = []
    private(set) var windowReads = 0

    func gamePID() -> Int32? {
        pid
    }

    func windows() -> [WindowEntry] {
        windowReads += 1
        return entries
    }

    func displays() -> [LockDisplay] {
        screens
    }

    func changeDisplays(_ displays: [LockDisplay]) {
        screens = displays
        onDisplaysChanged?()
    }
}
