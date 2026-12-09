import SebLolUtilsCore

/// In-memory lock area setting.
final class FakeLockAreaStore: LockAreaStore {

    var stored = LockAreaSetting.gameWindow
    private(set) var saveCount = 0

    func load() -> LockAreaSetting {
        stored
    }

    func save(_ setting: LockAreaSetting) {
        stored = setting
        saveCount += 1
    }
}
