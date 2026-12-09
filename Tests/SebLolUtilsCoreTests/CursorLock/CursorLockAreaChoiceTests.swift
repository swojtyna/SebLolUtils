import SebLolUtilsCore
import Testing

@Suite("Cursor Lock: choosing the lock area")
struct CursorLockAreaChoiceTests {

    private let match = CursorLockFixture.match

    @Test("Picking a preset saves it and locks to it at once")
    func preset() {
        let ports = CursorLockPorts()
        let sut = CursorLockFeature(environment: ports.environment)
        sut.launch(match)
        var changes = 0
        sut.onChange = { changes += 1 }

        sut.perform(.toggleOption(LockAreaPreset.wholeDisplay.id))

        #expect(ports.store.stored == LockAreaSetting(kind: .wholeDisplay))
        #expect(ports.tap.clamp == LockClamp(rect: ScreenRect(x: 0, y: 0, width: 1919, height: 1079)))
        #expect(changes == 1)
    }

    @Test("Custom…: the dialog starts from the detected window; the answer is saved with the display layout")
    func custom() {
        let ports = CursorLockPorts()
        let size = CustomAreaSize(width: 1600, height: 900)
        ports.prompt.answer = CustomAreaRequest(size: size, displayID: "B", anchor: .centered)
        let sut = CursorLockFeature(environment: ports.environment)
        sut.launch(match)

        sut.perform(.toggleOption(LockAreaPreset.custom.id))

        let layout = DisplayLayout.fingerprint([CursorLockFixture.displayA, CursorLockFixture.displayB])
        #expect(ports.prompt.drafts.first?.width == 1280)
        #expect(ports.prompt.drafts.first?.selectedDisplayID == "A")
        #expect(ports.store.stored.layout == layout)
        #expect(ports.tap.clamp?.rect == ScreenRect(x: 2080, y: 90, width: 1599, height: 899))
    }

    @Test("Custom… cancelled: nothing saved")
    func customCancelled() {
        let ports = CursorLockPorts()
        let sut = CursorLockFeature(environment: ports.environment)
        sut.launch(match)

        sut.perform(.toggleOption(LockAreaPreset.custom.id))

        #expect(ports.store.saveCount == 0)
        #expect(ports.tap.clamp == CursorLockFixture.windowClamp)
    }

    @Test("Display layout changes: a custom area reverts to the game window, with a notice")
    func layoutChangeReverts() {
        let ports = CursorLockPorts()
        ports.store.stored = LockAreaSetting(
            kind: .size(width: 1600, height: 900, anchor: .centered),
            displayID: "B",
            layout: DisplayLayout.fingerprint(ports.windows.screens),
        )
        let sut = CursorLockFeature(environment: ports.environment)
        sut.launch(match)
        let customClamp = ports.tap.clamp

        ports.windows.changeDisplays([CursorLockFixture.displayA])

        #expect(customClamp?.rect.x == 2080)
        #expect(ports.store.stored == .gameWindow)
        #expect(ports.tap.clamp == CursorLockFixture.windowClamp)
        #expect(sut.presentation(for: match).notice != nil)
    }

    @Test("A corrupt stored size loads as the game window")
    func corruptSetting() {
        let ports = CursorLockPorts()
        ports.store.stored = LockAreaSetting(kind: .size(width: .infinity, height: 900, anchor: .centered))
        let sut = CursorLockFeature(environment: ports.environment)

        sut.launch(match)

        #expect(ports.tap.clamp == CursorLockFixture.windowClamp)
    }

    @Test("Raw Mouse keeps holding when Cursor Lock is turned off; each feature is independent")
    func independentOfRawMouse() {
        let ports = CursorLockPorts()
        let rawMouse = FakeFeature(.rawMouse)
        let settings = FakeSettingsStore()
        settings.setEnabled(true, for: .rawMouse)
        settings.setEnabled(true, for: .cursorLock)
        let game = FakeGameMonitor()
        let cursorLock = CursorLockFeature(environment: ports.environment)
        let host = makeHost([rawMouse, cursorLock], game: game, settings: settings)
        host.launch()
        game.send(.frontmost)
        let lockedClamp = ports.tap.clamp

        host.toggle(.cursorLock)

        #expect(lockedClamp == CursorLockFixture.windowClamp)
        #expect(ports.tap.clamp == nil)
        #expect(rawMouse.lastContext?.isDesired == true)
    }
}

// MARK: - Helpers

private extension CursorLockAreaChoiceTests {

    func makeHost(_ features: [any Feature], game: FakeGameMonitor, settings: FakeSettingsStore) -> FeatureHost {
        FeatureHost(
            features: features,
            game: game,
            system: FakeSystemEvents(),
            settings: settings,
            permissions: PermissionMonitor(
                service: FakePermissionService(granted: [.inputMonitoring]),
                timer: FakeTimer(),
            ),
        )
    }
}
