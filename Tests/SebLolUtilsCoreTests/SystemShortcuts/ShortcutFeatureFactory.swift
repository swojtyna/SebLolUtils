import SebLolUtilsCore

/// Builds the feature under test from fakes the test owns.
enum ShortcutFeatureFactory {

    static func make(
        hotKeys: FakeSymbolicHotKeyService,
        groups: FakeShortcutGroupStore = FakeShortcutGroupStore(),
        journal: any Journal<SystemShortcutsRecord> = FakeJournal<SystemShortcutsRecord>(),
        termination: SpyTerminationGuard = SpyTerminationGuard(),
        bootSessionID: String = "boot-1",
        clock: FakeClock = FakeClock(),
        timer: FakeTimer = FakeTimer(),
    ) -> SystemShortcutsFeature {
        SystemShortcutsFeature(environment: SystemShortcutsEnvironment(
            hotKeys: hotKeys,
            groups: groups,
            journal: journal,
            bootSessionID: bootSessionID,
            termination: termination,
            logger: NoopLogSink(),
            clock: clock,
            timer: timer,
        ))
    }
}
