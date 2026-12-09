import SebLolUtilsCore
import Testing

@Suite("Raw Mouse journal")
struct RawMouseJournalTests {

    private let entry = RawMouseFakes.entry(RawMouseFakes.m1, original: 1_000)

    // MARK: - Load (launch recovery)

    @Test("No record: nothing, no journal calls")
    func noRecord() {
        let journal = FakeRawMouseJournal()

        #expect(makeSUT(journal).load() == .nothing)
        #expect(journal.operations.isEmpty)
    }

    @Test("Record from this boot: its entries are held")
    func sameBoot() {
        let journal = FakeRawMouseJournal(stored: RawMouseFakes.record([entry]))

        #expect(makeSUT(journal).load() == .held([entry]))
        #expect(journal.operations.isEmpty)
    }

    @Test("Record from this boot without devices: nothing")
    func sameBootEmpty() {
        let journal = FakeRawMouseJournal(stored: RawMouseFakes.record([]))

        #expect(makeSUT(journal).load() == .nothing)
    }

    @Test("Record from another boot: cleared, nothing held")
    func otherBoot() {
        let journal = FakeRawMouseJournal(stored: RawMouseFakes.record([entry], boot: "boot-0"))

        #expect(makeSUT(journal).load() == .nothing)
        #expect(journal.operations == [.clear])
    }

    @Test("Corrupt record: moved aside")
    func corrupt() {
        let journal = FakeRawMouseJournal(stored: .corrupt)

        #expect(makeSUT(journal).load() == .corruptMovedAside)
        #expect(journal.operations == [.moveCorruptAside])
    }

    // MARK: - Write

    @Test("Entries are saved with the boot session and the clock's time")
    func saves() {
        let journal = FakeRawMouseJournal()
        let clock = FakeClock()
        clock.advance(by: 5)

        let saved = makeSUT(journal, clock: clock).write([entry])

        let record = RecoveryRecord(bootSessionID: "boot-1", updatedAt: clock.now, devices: [entry])
        #expect(saved)
        #expect(journal.operations == [.save(record)])
    }

    @Test("No entries clear the record")
    func clears() {
        let journal = FakeRawMouseJournal()

        #expect(makeSUT(journal).write([]))
        #expect(journal.operations == [.clear])
    }

    @Test("A failing save returns false and logs once")
    func failure() {
        let journal = FakeRawMouseJournal()
        journal.failSaves = true
        let logger = SpyLogSink()

        let saved = makeSUT(journal, logger: logger).write([entry])

        #expect(!saved)
        #expect(logger.entries.count == 1)
    }
}

// MARK: - Private

private extension RawMouseJournalTests {

    func makeSUT(
        _ journal: FakeRawMouseJournal,
        clock: FakeClock = FakeClock(),
        logger: SpyLogSink = SpyLogSink(),
    ) -> RawMouseJournal {
        RawMouseJournal(journal: journal, bootSessionID: "boot-1", clock: clock, logger: logger)
    }
}
