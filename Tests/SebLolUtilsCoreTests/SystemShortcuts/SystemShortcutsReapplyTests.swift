import SebLolUtilsCore
import Testing

/// match-profile.md §4 C7: a hot key something turns back on mid-match is turned off again, at most 3 times per 60 s;
/// then the feature stops for that hot key and says so instead of claiming it is blocked.
@Suite("Block System Shortcuts: re-check during the match")
@MainActor
struct SystemShortcutsReapplyTests {

    @Test("P2 regression: a hot key turned back on mid-match is turned off again on the next reconcile")
    func reconcileReDisables() {
        let hotKeys = FakeSymbolicHotKeyService()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys)
        sut.launch(ShortcutContexts.inMatch)
        sut.reconcile(ShortcutContexts.inMatch)
        let off = hotKeys.disabledHotKeys
        let victim = off.min() ?? 0
        hotKeys.runtime[victim] = true

        sut.reconcile(ShortcutContexts.inMatch)

        #expect(!hotKeys.isEnabled(victim))
        #expect(sut.status == .active(count: off.count))
    }

    @Test("A tick re-checks while hot keys are held; the timer stops once nothing is held")
    func tickReDisables() {
        let hotKeys = FakeSymbolicHotKeyService()
        let timer = FakeTimer()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, timer: timer)
        sut.reconcile(ShortcutContexts.inMatch)
        let running = timer.isRunning
        hotKeys.runtime[79] = true

        timer.fire()
        let reDisabled = !hotKeys.isEnabled(79)
        sut.reconcile(ShortcutContexts.afterMatch)

        #expect(running)
        #expect(reDisabled)
        #expect(!timer.isRunning)
    }

    @Test("Turned back on a 4th time within 60 s: left on, not counted, journal updated, warning shown")
    func conflictStops() {
        let hotKeys = FakeSymbolicHotKeyService()
        let clock = FakeClock()
        let timer = FakeTimer()
        let journal = FakeJournal<SystemShortcutsRecord>()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, journal: journal, clock: clock, timer: timer)
        sut.reconcile(ShortcutContexts.inMatch)
        let off = hotKeys.disabledHotKeys

        reEnable(79, times: 4, in: hotKeys, clock: clock, timer: timer)
        let callsAfterConflict = hotKeys.setCalls.count
        timer.fire()

        #expect(hotKeys.isEnabled(79))
        #expect(hotKeys.setCalls.count == callsAfterConflict)
        #expect(sut.status == .conflict(count: 1))
        #expect(journal.stored == .record(SystemShortcutsRecord(
            bootSessionID: "boot-1",
            disabledHotKeys: off.subtracting([79]),
        )))
        #expect(sut.presentation(for: ShortcutContexts.inMatch).warnings.count == 1)
    }

    @Test("Re-enables more than 60 s apart are turned off again every time")
    func spacedReEnables() {
        let hotKeys = FakeSymbolicHotKeyService()
        let clock = FakeClock()
        let timer = FakeTimer()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, clock: clock, timer: timer)
        sut.reconcile(ShortcutContexts.inMatch)

        for _ in 0 ..< 5 {
            hotKeys.runtime[79] = true
            clock.advance(by: 30)
            timer.fire()
        }

        #expect(!hotKeys.isEnabled(79))
        #expect(sut.status == .active(count: hotKeys.disabledHotKeys.count))
    }

    @Test("A stopped hot key is tried again in the next match, and right away on Try Again")
    func conflictResets() {
        let hotKeys = FakeSymbolicHotKeyService()
        let timer = FakeTimer()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, timer: timer)
        sut.reconcile(ShortcutContexts.inMatch)
        for _ in 0 ..< 4 {
            hotKeys.runtime[79] = true
            timer.fire()
        }

        sut.perform(.retry)
        let afterRetry = hotKeys.isEnabled(79)
        for _ in 0 ..< 4 {
            hotKeys.runtime[79] = true
            timer.fire()
        }
        sut.reconcile(ShortcutContexts.afterMatch)
        sut.reconcile(ShortcutContexts.inMatch)

        #expect(!afterRetry)
        #expect(!hotKeys.isEnabled(79))
        #expect(sut.status == .active(count: hotKeys.disabledHotKeys.count))
    }

    @Test("R2V: focus loss (⌘Tab) resets neither the 3 per 60 s budget nor the warning; the match end does")
    func budgetKeptAcrossFocusLoss() {
        let hotKeys = FakeSymbolicHotKeyService()
        let clock = FakeClock()
        let timer = FakeTimer()
        let sut = ShortcutFeatureFactory.make(hotKeys: hotKeys, clock: clock, timer: timer)
        var redisables = 0
        for _ in 0 ..< 3 {
            sut.reconcile(ShortcutContexts.inMatch)
            redisables += reEnableCounting(79, times: 3, in: hotKeys, clock: clock, timer: timer)
            sut.reconcile(ShortcutContexts.gameInBackground)
        }
        let warningInBackground = sut.status
        sut.reconcile(ShortcutContexts.inMatch)
        let leftOn = hotKeys.isEnabled(79)
        sut.reconcile(ShortcutContexts.afterMatch)
        sut.reconcile(ShortcutContexts.inMatch)

        #expect(redisables == 3)
        #expect(warningInBackground == .conflict(count: 1))
        #expect(leftOn)
        #expect(!hotKeys.isEnabled(79))
    }

    // MARK: - Helpers

    /// Something turns `hotKey` back on `times` times, 10 s apart; each time a tick follows.
    private func reEnable(
        _ hotKey: Int,
        times: Int,
        in hotKeys: FakeSymbolicHotKeyService,
        clock: FakeClock,
        timer: FakeTimer,
    ) {
        for _ in 0 ..< times {
            hotKeys.runtime[hotKey] = true
            clock.advance(by: 10)
            timer.fire()
        }
    }

    /// Like `reEnable`, 2 s apart; returns how many times the feature turned `hotKey` off again.
    private func reEnableCounting(
        _ hotKey: Int,
        times: Int,
        in hotKeys: FakeSymbolicHotKeyService,
        clock: FakeClock,
        timer: FakeTimer,
    ) -> Int {
        (0 ..< times).reduce(into: 0) { count, _ in
            hotKeys.runtime[hotKey] = true
            clock.advance(by: 2)
            timer.fire()
            count += hotKeys.isEnabled(hotKey) ? 0 : 1
        }
    }
}
