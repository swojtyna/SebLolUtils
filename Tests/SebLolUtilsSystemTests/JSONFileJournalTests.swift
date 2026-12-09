import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("JSON file journal")
struct JSONFileJournalTests {

    private let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("SebLolUtilsTests-\(UUID().uuidString)", isDirectory: true)

    @Test("Any record type round-trips under its own file name")
    func roundTrip() throws {
        let sut = makeSUT()
        let record = SampleJournalRecord(bootSessionID: "boot-A", corner: 4)

        try sut.save(record)

        #expect(sut.load() == .record(record))
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["sample-recovery.json"])
        cleanUp()
    }

    @Test("A record of another version counts as corrupt; its corrupt copy is named after the journal")
    func otherVersion() throws {
        let sut = makeSUT()
        try sut.save(SampleJournalRecord(version: 1, bootSessionID: "boot-A", corner: 4))

        let loaded = sut.load()
        try sut.moveCorruptAside()

        #expect(loaded == .corrupt)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path)
            == ["sample-recovery.json.corrupt-1796829000"])
        cleanUp()
    }

    @Test("Two journals in one directory never touch each other's file")
    func separateFiles() throws {
        let sample = makeSUT()
        let rawMouse = JSONFileJournal<RecoveryRecord>(directory: directory, fileName: RawMouseJournal.fileName)
        try sample.save(SampleJournalRecord(bootSessionID: "boot-A", corner: 1))

        try rawMouse.clear()

        #expect(sample.load() == .record(SampleJournalRecord(bootSessionID: "boot-A", corner: 1)))
        #expect(rawMouse.load() == .none)
        cleanUp()
    }
}

// MARK: - Helpers

private extension JSONFileJournalTests {

    func makeSUT() -> JSONFileJournal<SampleJournalRecord> {
        JSONFileJournal(
            directory: directory,
            fileName: "sample-recovery.json",
            now: { Date(timeIntervalSince1970: 1_796_829_000) },
        )
    }

    func cleanUp() {
        try? FileManager.default.removeItem(at: directory)
    }
}
