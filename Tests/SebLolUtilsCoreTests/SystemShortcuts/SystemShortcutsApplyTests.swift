import SebLolUtilsCore
import Testing

@Suite("Block System Shortcuts: apply")
struct SystemShortcutsApplyTests {

    private let allHotKeys = Set(ShortcutGroup.allCases.flatMap(\.hotKeys))

    @Test("Match frontmost: journal lists the enabled hot keys before any call; disabled ones are left alone")
    func journalBeforeCalls() {
        let hotKeys = FakeSymbolicHotKeyService()
        hotKeys.runtime = [118: false, 163: false]
        let journal = FakeJournal<SystemShortcutsRecord>()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)

        sut.reconcile(ShortcutContexts.inMatch)

        let expected = allHotKeys.subtracting([118, 163])
        #expect(journal.operations.first == .save(SystemShortcutsRecord(
            bootSessionID: "boot-1",
            disabledHotKeys: expected,
        )))
        #expect(Set(hotKeys.setCalls.map(\.hotKey)) == expected)
        #expect(hotKeys.setCalls.allSatisfy { !$0.enabled })
        #expect(sut.status == .active(count: expected.count))
    }

    @Test("⌘Tab and screenshots are never touched")
    func neverBlocked() {
        let hotKeys = FakeSymbolicHotKeyService()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys)

        sut.reconcile(ShortcutContexts.inMatch)

        #expect(hotKeys.setCalls.allSatisfy { !ShortcutGroup.neverBlocked.contains($0.hotKey) })
    }

    @Test(
        "Nothing applied outside a frontmost match or while off",
        arguments: [
            ShortcutContexts.lobby,
            ShortcutContexts.gameInBackground,
            FeatureContext(
                league: LeagueState(match: .background, isClientOpen: true),
                policy: .whileRunning,
                isEnabled: true,
            ),
            ShortcutContexts.afterMatch,
            FeatureContext(league: ShortcutContexts.match, isEnabled: false),
        ],
    )
    func notDesired(context: FeatureContext) {
        let hotKeys = FakeSymbolicHotKeyService()
        let journal = FakeJournal<SystemShortcutsRecord>()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)

        sut.reconcile(context)

        #expect(hotKeys.setCalls.isEmpty)
        #expect(journal.operations.isEmpty)
    }

    @Test("Only checked groups are blocked")
    func uncheckedGroups() {
        let hotKeys = FakeSymbolicHotKeyService()
        let groups = FakeShortcutGroupStore(unblocked: [.missionControl, .spaces, .spotlight])
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, groups: groups)

        sut.reconcile(ShortcutContexts.inMatch)

        #expect(hotKeys.setCalls == [.init(hotKey: 163, enabled: false)])
    }

    @Test("A second reconcile with the same context makes no calls")
    func idempotent() {
        let hotKeys = FakeSymbolicHotKeyService()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys)
        sut.reconcile(ShortcutContexts.inMatch)
        let callsAfterFirst = hotKeys.setCalls.count

        sut.reconcile(ShortcutContexts.inMatch)

        #expect(hotKeys.setCalls.count == callsAfterFirst)
    }

    @Test("A failing call leaves the others applied, is not journaled and not retried until Try Again")
    func failingCall() {
        let hotKeys = FakeSymbolicHotKeyService()
        hotKeys.failing = [64]
        let journal = FakeJournal<SystemShortcutsRecord>()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal)

        sut.reconcile(ShortcutContexts.inMatch)
        sut.reconcile(ShortcutContexts.inMatch)

        #expect(hotKeys.setCalls.count(where: { $0.hotKey == 64 }) == 1)
        #expect(hotKeys.disabledHotKeys == allHotKeys.subtracting([64]))
        #expect(journal.stored == .record(SystemShortcutsRecord(
            bootSessionID: "boot-1",
            disabledHotKeys: allHotKeys.subtracting([64]),
        )))
        #expect(sut.status == .applyFailed(count: 1))

        hotKeys.failing = []
        sut.perform(.retry)

        #expect(hotKeys.disabledHotKeys == allHotKeys)
        #expect(sut.status == .active(count: allHotKeys.count))
    }

    @Test("Journal cannot be saved: no hot key is turned off")
    func journalFails() {
        let hotKeys = FakeSymbolicHotKeyService()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: FailingShortcutsJournal())

        sut.reconcile(ShortcutContexts.inMatch)

        #expect(hotKeys.setCalls.isEmpty)
        #expect(sut.status == .applyFailed(count: 0))
    }

    @Test("Sudden termination is disabled while anything is off and allowed again after restore")
    func terminationGuard() {
        let hotKeys = FakeSymbolicHotKeyService()
        let termination = SpyTerminationGuard()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, termination: termination)

        sut.reconcile(ShortcutContexts.inMatch)
        sut.reconcile(ShortcutContexts.inMatch)
        sut.reconcile(ShortcutContexts.afterMatch)

        #expect(termination.calls == [false, true])
    }
}
