import Foundation
import SebLolUtilsCore
import Testing

@Suite("Recovery record writer")
struct RecoveryRecordWriterTests {

    private let entry = RawMouseFakes.entry(RawMouseFakes.m1, original: 1_000)

    @Test("Entries are saved with the boot session and the clock's time")
    func saves() {
        let store = InMemoryRecoveryStore()
        let clock = ManualClock()
        clock.advance(by: 5)

        let saved = makeSUT(store, clock: clock).write([entry])

        let record = RecoveryRecord(bootSessionID: "boot-1", updatedAt: clock.now, devices: [entry])
        #expect(saved)
        #expect(store.operations == [.save(record)])
    }

    @Test("No entries clear the record")
    func clears() {
        let store = InMemoryRecoveryStore()

        #expect(makeSUT(store).write([]))
        #expect(store.operations == [.clear])
    }

    @Test("A failing save returns false and logs once")
    func failure() {
        let store = InMemoryRecoveryStore()
        store.failSaves = true
        let logger = SpyLogSink()

        let saved = makeSUT(store, logger: logger).write([entry])

        #expect(!saved)
        #expect(logger.entries.count == 1)
    }
}

// MARK: - Private

private extension RecoveryRecordWriterTests {

    func makeSUT(
        _ store: InMemoryRecoveryStore,
        clock: ManualClock = ManualClock(),
        logger: SpyLogSink = SpyLogSink(),
    ) -> RecoveryRecordWriter {
        RecoveryRecordWriter(store: store, bootSessionID: "boot-1", clock: clock, logger: logger)
    }
}
