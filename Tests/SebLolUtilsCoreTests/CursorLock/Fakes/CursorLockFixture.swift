import SebLolUtilsCore

/// Shared values for Cursor Lock controller tests.
enum CursorLockFixture {

    static let displayA = LockDisplay(
        id: "A",
        bounds: ScreenRect(x: 0, y: 0, width: 1920, height: 1080),
        scale: 2,
        name: "DELL A",
    )
    static let displayB = LockDisplay(
        id: "B",
        bounds: ScreenRect(x: 1920, y: 0, width: 1920, height: 1080),
        scale: 2,
        name: "DELL B",
    )
    static let windowEntry = WindowEntry(
        pid: 42,
        bounds: ScreenRect(x: 100, y: 100, width: 1280, height: 720),
        layer: 1000,
        alpha: 1,
    )
    static let windowClamp = LockClamp(rect: ScreenRect(x: 101, y: 101, width: 1278, height: 718))
    static let match = FeatureContext(league: LeagueState(match: .frontmost, isClientOpen: true), isEnabled: true)
}
