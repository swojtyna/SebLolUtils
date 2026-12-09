import SebLolUtilsCore

/// The six features' rows for one preview state, as `FeatureHost` reports them, each built with the feature's own
/// menu text. A nil status means the feature is off.
struct PreviewFeatures {

    var rawMouse: RawMouseStatus?
    var rawMouseNotice: RecoveryNotice?
    var cursorLock: CursorLockStatus?
    var cursorLockMissing: [Permission] = []
    var hotCorners: HotCornersStatus?
    var shake: ShakeToLocateStatus?
    var restore: CursorRestoreStatus?
    var shortcuts: SystemShortcutsStatus?

    static let display = LockDisplay(
        id: "main",
        bounds: ScreenRect(x: 0, y: 0, width: 1920, height: 1080),
        scale: 2,
        name: "Built-in Display",
    )

    /// In the app's registration order (`AppModel.makeFeatures`); the menu groups them.
    func rows(_ league: LeagueState) -> [FeatureRowState] {
        [
            rawMouseRow(league), cursorLockRow(league), hotCornersRow(league), shakeRow(league), restoreRow(league),
            shortcutsRow(league),
        ]
    }
}

// MARK: - Private

private extension PreviewFeatures {

    func rawMouseRow(_ league: LeagueState) -> FeatureRowState {
        let presentation = RawMouseMenuText.presentation(
            isEnabled: rawMouse != nil,
            status: rawMouse ?? .off,
            notice: rawMouseNotice,
            league: league,
        )
        return FeatureRowState(
            descriptor: RawMouseMenuText.descriptor,
            isEnabled: rawMouse != nil,
            presentation: presentation,
        )
    }

    func cursorLockRow(_ league: LeagueState) -> FeatureRowState {
        let context = FeatureContext(
            league: league,
            isEnabled: cursorLock != nil,
            hasPermissions: cursorLockMissing.isEmpty,
        )
        let presentation = CursorLockMenuText.presentation(
            context: context,
            status: cursorLock ?? .off,
            setting: .gameWindow,
            gameDisplay: Self.display,
            notice: nil,
        )
        return FeatureRowState(
            descriptor: CursorLockMenuText.descriptor,
            isEnabled: cursorLock != nil,
            presentation: presentation,
            missingPermissions: cursorLockMissing,
        )
    }

    func hotCornersRow(_ league: LeagueState) -> FeatureRowState {
        let presentation = HotCornersMenuText.presentation(
            isEnabled: hotCorners != nil,
            status: hotCorners ?? .off,
            notice: nil,
            league: league,
        )
        return FeatureRowState(
            descriptor: HotCornersMenuText.descriptor,
            isEnabled: hotCorners != nil,
            presentation: presentation,
        )
    }

    func shakeRow(_ league: LeagueState) -> FeatureRowState {
        let presentation = ShakeToLocateMenuText.presentation(
            isEnabled: shake != nil,
            status: shake ?? .idle,
            notice: nil,
            league: league,
        )
        return FeatureRowState(
            descriptor: ShakeToLocateMenuText.descriptor,
            isEnabled: shake != nil,
            presentation: presentation,
        )
    }

    func restoreRow(_ league: LeagueState) -> FeatureRowState {
        let presentation = CursorRestoreMenuText.presentation(
            isEnabled: restore != nil,
            status: restore ?? .idle,
            league: league,
        )
        return FeatureRowState(
            descriptor: CursorRestoreMenuText.descriptor,
            isEnabled: restore != nil,
            presentation: presentation,
        )
    }

    func shortcutsRow(_ league: LeagueState) -> FeatureRowState {
        let presentation = SystemShortcutsMenuText.presentation(
            isEnabled: shortcuts != nil,
            status: shortcuts ?? .idle,
            notice: nil,
            blockedGroups: Set(ShortcutGroup.allCases),
            league: league,
        )
        return FeatureRowState(
            descriptor: SystemShortcutsMenuText.descriptor,
            isEnabled: shortcuts != nil,
            presentation: presentation,
        )
    }
}
