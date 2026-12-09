import SebLolUtilsCore
import Testing

@Suite("Block System Shortcuts: launch recovery")
struct SystemShortcutsRecoveryTests {

    @Test("Record from the same boot (crash): hot keys restored at launch, notice shown")
    func sameBoot() {
        let hotKeys = FakeSymbolicHotKeyService()
        hotKeys.runtime = [79: false, 81: false]
        let journal = FakeJournal<SystemShortcutsRecord>(
            stored: .record(SystemShortcutsRecord(bootSessionID: "boot-1", disabledHotKeys: [79, 81])),
        )
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)

        sut.launch(FeatureContext())

        #expect(hotKeys.setCalls == [.init(hotKey: 79, enabled: true), .init(hotKey: 81, enabled: true)])
        #expect(journal.stored == .none)
        #expect(sut.presentation(for: FeatureContext()).notice != nil)
    }

    @Test("Record from another boot: cleared without calls")
    func otherBoot() {
        let hotKeys = FakeSymbolicHotKeyService()
        let journal = FakeJournal<SystemShortcutsRecord>(
            stored: .record(SystemShortcutsRecord(bootSessionID: "boot-0", disabledHotKeys: [79])),
        )
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)

        sut.launch(FeatureContext())

        #expect(hotKeys.setCalls.isEmpty)
        #expect(journal.operations == [.clear])
    }

    @Test("After a logout in the same boot the hot keys are already back: no calls, journal cleared")
    func afterLogout() {
        let hotKeys = FakeSymbolicHotKeyService()
        let journal = FakeJournal<SystemShortcutsRecord>(
            stored: .record(SystemShortcutsRecord(bootSessionID: "boot-1", disabledHotKeys: [79])),
        )
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)

        sut.launch(FeatureContext())

        #expect(hotKeys.setCalls.isEmpty)
        #expect(journal.stored == .none)
    }

    @Test("Corrupt record: moved aside, no calls, notice shown")
    func corrupt() {
        let hotKeys = FakeSymbolicHotKeyService()
        let journal = FakeJournal<SystemShortcutsRecord>(stored: .corrupt)
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)

        sut.launch(FeatureContext())

        #expect(hotKeys.setCalls.isEmpty)
        #expect(journal.operations == [.moveCorruptAside])
        #expect(sut.presentation(for: FeatureContext()).notice != nil)
    }

    @Test("Clear Notice drops the recovery line")
    func clearNotice() {
        let hotKeys = FakeSymbolicHotKeyService()
        let journal = FakeJournal<SystemShortcutsRecord>(stored: .corrupt)
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)
        sut.launch(FeatureContext())

        sut.perform(.clearNotice)

        #expect(sut.presentation(for: FeatureContext()).notice == nil)
    }
}
