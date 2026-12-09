import SebLolUtilsCore

/// The fakes behind one `CursorLockFeature`, created by the test. By default the game window is on display A.
final class CursorLockPorts {

    let tap = FakeEdgeGuardTap()
    let windows = FakeGameWindowSource()
    let cursor = FakeCursorPosition()
    let store = FakeLockAreaStore()
    let prompt = FakeCustomAreaPrompt()
    let timer = FakeTimer()
    let log = SpyLogSink()

    init(withWindow: Bool = true) {
        windows.screens = [CursorLockFixture.displayA, CursorLockFixture.displayB]
        windows.entries = withWindow ? [CursorLockFixture.windowEntry] : []
    }

    var environment: CursorLockEnvironment {
        CursorLockEnvironment(
            tap: tap,
            windows: windows,
            cursor: cursor,
            store: store,
            prompt: prompt,
            timer: timer,
            logger: log,
        )
    }
}
