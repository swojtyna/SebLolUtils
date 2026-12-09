import SebLolUtilsCore
import Testing

@Suite("Journal recovery")
struct JournalRecoveryTests {

    private let thisBoot = TestJournalRecord(bootSessionID: "boot-1", value: 7)
    private let earlierBoot = TestJournalRecord(bootSessionID: "boot-0", value: 7)

    @Test("Nothing stored: nothing to do, nothing touched")
    func empty() {
        let journal = FakeJournal<TestJournalRecord>()

        let result = makeSUT(journal).load()

        #expect(result == .nothing)
        #expect(journal.operations.isEmpty)
    }

    @Test("A corrupt record is moved aside and never acted on")
    func corrupt() {
        let journal = FakeJournal<TestJournalRecord>(stored: .corrupt)

        let result = makeSUT(journal).load()

        #expect(result == .corruptMovedAside)
        #expect(journal.operations == [.moveCorruptAside])
    }

    @Test("Boot scope: a record from this boot is restored, one from an earlier boot is cleared without restoring")
    func bootScope() {
        let current = FakeJournal(stored: .record(thisBoot))
        let earlier = FakeJournal(stored: .record(earlierBoot))

        let restored = makeSUT(current, scope: .boot).load()
        let dropped = makeSUT(earlier, scope: .boot).load()

        #expect(restored == .restore(thisBoot))
        #expect(current.operations.isEmpty)
        #expect(dropped == .nothing)
        #expect(earlier.operations == [.clear])
    }

    @Test("Persistent scope: a record from any boot is restored")
    func persistentScope() {
        let journal = FakeJournal(stored: .record(earlierBoot))

        let result = makeSUT(journal, scope: .persistent).load()

        #expect(result == .restore(earlierBoot))
        #expect(journal.operations.isEmpty)
    }

    @Test("Process scope: a stray record is cleared, nothing restored")
    func processScope() {
        let journal = FakeJournal(stored: .record(thisBoot))

        let result = makeSUT(journal, scope: .process).load()

        #expect(result == .nothing)
        #expect(journal.operations == [.clear])
    }

    @Test("The scope defaults to the record type's own")
    func defaultScope() {
        let journal = FakeJournal(stored: .record(earlierBoot))

        let result = JournalRecovery(journal: journal, bootSessionID: "boot-1", logger: SpyLogSink(), featureName: "X")
            .load()

        #expect(TestJournalRecord.scope == .persistent)
        #expect(result == .restore(earlierBoot))
    }

    @Test("A failed clear is logged with the feature's name")
    func failedClearIsLogged() {
        let journal = FakeJournal(stored: .record(earlierBoot))
        journal.failClear = true
        let logger = SpyLogSink()

        _ = JournalRecovery(
            journal: journal,
            scope: .boot,
            bootSessionID: "boot-1",
            logger: logger,
            featureName: "Hot Corners",
        ).load()

        #expect(logger.entries.contains { $0.message.hasPrefix("Hot Corners: could not clear") })
    }
}

// MARK: - Helpers

private extension JournalRecoveryTests {

    func makeSUT(
        _ journal: FakeJournal<TestJournalRecord>,
        scope: RecoveryScope = .persistent,
    ) -> JournalRecovery<TestJournalRecord> {
        JournalRecovery(journal: journal, scope: scope, bootSessionID: "boot-1", logger: SpyLogSink(), featureName: "X")
    }
}
