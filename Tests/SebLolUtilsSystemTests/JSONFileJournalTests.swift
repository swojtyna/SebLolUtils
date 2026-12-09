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

    @Test("The directory is created 0700, the file 0600, with no temporary file left behind")
    func permissions() throws {
        let sut = makeSUT()

        try sut.save(SampleJournalRecord(bootSessionID: "boot-A", corner: 4))
        try sut.save(SampleJournalRecord(bootSessionID: "boot-A", corner: 5))

        #expect(try mode(of: directory.path) == 0o700)
        #expect(try mode(of: sut.fileURL.path) == 0o600)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["sample-recovery.json"])
        #expect(sut.load() == .record(SampleJournalRecord(bootSessionID: "boot-A", corner: 5)))
        cleanUp()
    }

    @Test("An existing directory with wider permissions is narrowed to 0700 on save")
    func narrowsExistingDirectory() throws {
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o755],
        )
        let sut = makeSUT()

        try sut.save(SampleJournalRecord(bootSessionID: "boot-A", corner: 4))

        #expect(try mode(of: directory.path) == 0o700)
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

    func mode(of path: String) throws -> Int {
        let attributes = try FileManager.default.attributesOfItem(atPath: path)
        return (attributes[.posixPermissions] as? NSNumber)?.intValue ?? -1
    }

    func cleanUp() {
        try? FileManager.default.removeItem(at: directory)
    }
}
