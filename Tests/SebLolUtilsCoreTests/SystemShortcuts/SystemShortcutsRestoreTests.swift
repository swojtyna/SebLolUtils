import SebLolUtilsCore
import Testing

@Suite("Block System Shortcuts: restore")
struct SystemShortcutsRestoreTests {

    private let allHotKeys = Set(ShortcutGroup.allCases.flatMap(\.hotKeys))

    @Test(
        "Match ends, game loses focus, feature off or quit: every hot key comes back and the journal is cleared",
        arguments: [
            ShortcutContexts.afterMatch,
            ShortcutContexts.gameInBackground,
            FeatureContext(league: ShortcutContexts.match, isEnabled: false),
        ],
    )
    func restoresAll(context: FeatureContext) {
        let hotKeys = FakeSymbolicHotKeyService()
        let journal = FakeJournal<SystemShortcutsRecord>()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)
        sut.reconcile(ShortcutContexts.inMatch)

        sut.reconcile(context)

        #expect(hotKeys.disabledHotKeys.isEmpty)
        #expect(journal.stored == .none)
        #expect(sut.status == .idle)
    }

    @Test("Shutdown restores synchronously")
    func shutdown() {
        let hotKeys = FakeSymbolicHotKeyService()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys)
        sut.reconcile(ShortcutContexts.inMatch)

        sut.shutdown()

        #expect(hotKeys.disabledHotKeys.isEmpty)
    }

    @Test("A shortcut the user turned off in System Settings mid-match stays off")
    func userSavedOff() {
        let hotKeys = FakeSymbolicHotKeyService()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys)
        sut.reconcile(ShortcutContexts.inMatch)
        hotKeys.saved[79] = false

        sut.reconcile(ShortcutContexts.afterMatch)

        #expect(hotKeys.disabledHotKeys == [79])
        #expect(!hotKeys.setCalls.contains(.init(hotKey: 79, enabled: true)))
        #expect(sut.status == .idle)
    }

    @Test("A hot key missing from the saved settings (Apple default) is enabled again")
    func missingSavedIsEnabled() {
        let hotKeys = FakeSymbolicHotKeyService()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys)
        sut.reconcile(ShortcutContexts.inMatch)

        sut.reconcile(ShortcutContexts.afterMatch)

        #expect(hotKeys.setCalls.contains(.init(hotKey: 64, enabled: true)))
    }

    @Test("A hot key something else already enabled again gets no call")
    func alreadyEnabled() {
        let hotKeys = FakeSymbolicHotKeyService()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys)
        sut.reconcile(ShortcutContexts.inMatch)
        hotKeys.runtime[64] = true

        sut.reconcile(ShortcutContexts.afterMatch)

        #expect(!hotKeys.setCalls.contains(.init(hotKey: 64, enabled: true)))
    }

    @Test("Unchecking a group mid-match gives back only that group")
    func uncheckGroupMidMatch() {
        let hotKeys = FakeSymbolicHotKeyService()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys)
        sut.reconcile(ShortcutContexts.inMatch)

        sut.perform(.toggleOption(ShortcutGroup.spotlight.rawValue))

        #expect(hotKeys.disabledHotKeys == allHotKeys.subtracting(ShortcutGroup.spotlight.hotKeys))
    }

    @Test("A failed restore stays in the journal, shows Restore pending and is retried by Restore Now")
    func failedRestore() {
        let hotKeys = FakeSymbolicHotKeyService()
        let journal = FakeJournal<SystemShortcutsRecord>()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)
        sut.reconcile(ShortcutContexts.inMatch)
        hotKeys.failing = [163]

        sut.reconcile(ShortcutContexts.afterMatch)

        #expect(journal.stored == .record(SystemShortcutsRecord(bootSessionID: "boot-1", disabledHotKeys: [163])))
        #expect(sut.status == .restorePending)

        hotKeys.failing = []
        sut.perform(.restoreNow)

        #expect(hotKeys.disabledHotKeys.isEmpty)
        #expect(journal.stored == .none)
    }
}
