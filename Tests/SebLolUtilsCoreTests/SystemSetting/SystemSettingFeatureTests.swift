import SebLolUtilsCore
import Testing

@Suite("System setting feature helper")
@MainActor
struct SystemSettingFeatureTests {

    private let record = TestJournalRecord(bootSessionID: "boot-1", value: 4)

    @Test("Recovery returns a persistent record to give back and shows no notice by itself")
    func recoversRecord() {
        let journal = FakeJournal<TestJournalRecord>(stored: .record(record))
        let sut = makeSUT(journal: journal)

        #expect(sut.recover() == record)
        #expect(sut.notice == nil)
    }

    @Test("A corrupt journal is moved aside and noticed; Clear Notice drops it")
    func corrupt() {
        let journal = FakeJournal<TestJournalRecord>(stored: .corrupt)
        let sut = makeSUT(journal: journal)

        let recovered = sut.recover()
        let shown = sut.notice
        sut.clearNotice()

        #expect(recovered == nil)
        #expect(journal.operations == [.moveCorruptAside])
        #expect(shown == .corruptRecordMovedAside)
        #expect(sut.notice == nil)
    }

    @Test("Save and clear go to the journal; a failed clear is logged with the feature name")
    func saveAndClear() {
        let journal = FakeJournal<TestJournalRecord>()
        journal.failClear = true
        let logger = SpyLogSink()
        let sut = makeSUT(journal: journal, logger: logger)

        let saved = sut.save(record)
        sut.clear()

        #expect(saved)
        #expect(journal.operations == [.save(record), .clear])
        #expect(logger.entries == [SpyLogSink.Entry(level: .error, message: "Test: could not clear the journal")])
    }

    @Test("The termination lease hears changes only")
    func leaseChangesOnly() {
        let termination = SpyTerminationGuard()
        let sut = makeSUT(termination: termination)

        sut.setHolding(false)
        sut.setHolding(true)
        sut.setHolding(true)
        sut.setHolding(false)

        #expect(termination.calls == [false, true])
    }

    @Test("Released until the run ends, then free again")
    func release() {
        let sut = makeSUT()

        sut.releaseUntilRunEnds()
        let released = sut.isReleased
        sut.endRelease()

        #expect(released)
        #expect(!sut.isReleased)
    }

    // MARK: - Helpers

    private func makeSUT(
        journal: FakeJournal<TestJournalRecord> = FakeJournal(),
        termination: SpyTerminationGuard = SpyTerminationGuard(),
        logger: SpyLogSink = SpyLogSink(),
    ) -> SystemSettingFeature<TestJournalRecord> {
        SystemSettingFeature(
            journal: journal,
            bootSessionID: "boot-1",
            termination: termination,
            logger: logger,
            featureName: "Test",
        )
    }
}
