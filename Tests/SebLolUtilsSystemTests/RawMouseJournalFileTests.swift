import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("Raw Mouse journal file (v0.1 format)")
struct RawMouseJournalFileTests {

    // MARK: - Properties

    private let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("SebLolUtilsTests-\(UUID().uuidString)", isDirectory: true)

    // MARK: - Tests

    @Test("Missing file loads as none")
    func missing() {
        let sut = makeSUT()

        #expect(sut.load() == .none)
        cleanUp()
    }

    @Test("Save then load round-trips, creating the directory")
    func roundTrip() throws {
        let sut = makeSUT()
        let record = Self.record()

        try sut.save(record)

        #expect(sut.load() == .record(record))
        cleanUp()
    }

    @Test("Save writes the documented JSON keys")
    func format() throws {
        let sut = makeSUT()

        try sut.save(Self.record())

        let json = try String(contentsOf: sut.fileURL, encoding: .utf8)
        #expect(json.contains("\"bootSessionID\" : \"boot-A\""))
        #expect(json.contains("\"updatedAt\" : \"2026-12-09T15:10:00Z\""))
        #expect(json.contains("\"registryID\" : 4294971685"))
        #expect(!json.contains("\"name\""))
        cleanUp()
    }

    @Test("Save makes the file readable by the user only (0600)")
    func ownerOnly() throws {
        let sut = makeSUT()

        try sut.save(Self.record())

        let attributes = try FileManager.default.attributesOfItem(atPath: sut.fileURL.path)
        #expect((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o600)
        cleanUp()
    }

    @Test("Moving a corrupt record aside keeps only the newest corrupt copy")
    func keepsNewestCorruptCopy() throws {
        let sut = makeSUT()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let older = directory.appendingPathComponent("raw-mouse-recovery.json.corrupt-1700000000")
        try Data("old".utf8).write(to: older)
        try Data("{not json".utf8).write(to: sut.fileURL)

        try sut.moveCorruptAside()

        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        #expect(names == ["raw-mouse-recovery.json.corrupt-1796829000"])
        cleanUp()
    }

    @Test("Corrupt file loads as corrupt until it is moved aside")
    func corrupt() throws {
        let sut = makeSUT()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("{not json".utf8).write(to: sut.fileURL)

        #expect(sut.load() == .corrupt)
        #expect(sut.load() == .corrupt)
        try sut.moveCorruptAside()

        #expect(sut.load() == .none)
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        #expect(names == ["raw-mouse-recovery.json.corrupt-1796829000"])
        cleanUp()
    }

    @Test("Moving aside with no record is a no-op")
    func moveAsideWithoutRecord() throws {
        let sut = makeSUT()

        try sut.moveCorruptAside()

        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test("A record from a newer format version counts as corrupt")
    func newerVersion() throws {
        let sut = makeSUT()
        var record = Self.record()
        record.version = RecoveryRecord.currentVersion + 1
        try sut.save(record)

        #expect(sut.load() == .corrupt)
        cleanUp()
    }

    @Test("A file written by v0.1 loads unchanged, and saving it again writes the same bytes")
    func readsVersionOneFile() throws {
        let sut = makeSUT()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(Self.versionOneFile.utf8).write(to: sut.fileURL)

        let loaded = sut.load()
        try sut.save(Self.record())

        #expect(sut.fileURL.lastPathComponent == "raw-mouse-recovery.json")
        #expect(loaded == .record(Self.record()))
        #expect(try String(contentsOf: sut.fileURL, encoding: .utf8) == Self.versionOneFile)
        cleanUp()
    }

    @Test("A v0.1 file round-trips through RawMouseJournal: recovered as held, written back byte for byte")
    func versionOneRoundTripThroughRawMouseJournal() throws {
        let file = makeSUT()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(Self.versionOneFile.utf8).write(to: file.fileURL)
        let sut = RawMouseJournal(
            journal: file,
            bootSessionID: "boot-A",
            clock: FixedClock(now: Date(timeIntervalSince1970: 1_796_829_000)),
            logger: NoopLogSink(),
        )

        let loaded = sut.load()
        try FileManager.default.removeItem(at: file.fileURL)
        let written = sut.write(Self.record().devices)

        #expect(loaded == .held(Self.record().devices))
        #expect(written)
        #expect(try String(contentsOf: file.fileURL, encoding: .utf8) == Self.versionOneFile)
        cleanUp()
    }

    @Test("Clear removes the file and is a no-op when nothing is stored")
    func clear() throws {
        let sut = makeSUT()
        try sut.clear()
        try sut.save(Self.record())

        try sut.clear()

        #expect(sut.load() == .none)
        #expect(!FileManager.default.fileExists(atPath: sut.fileURL.path))
        cleanUp()
    }
}

// MARK: - Private

private extension RawMouseJournalFileTests {

    func makeSUT() -> JSONFileJournal<RecoveryRecord> {
        JSONFileJournal(
            directory: directory,
            fileName: RawMouseJournal.fileName,
            now: { Date(timeIntervalSince1970: 1_796_829_000) },
        )
    }

    func cleanUp() {
        try? FileManager.default.removeItem(at: directory)
    }

    /// `raw-mouse-recovery.json` as SebLolUtils v0.1.0 writes it for `record()`.
    static let versionOneFile = """
    {
      "bootSessionID" : "boot-A",
      "devices" : [
        {
          "globalAtCapture" : 98304,
          "key" : "HIDMouseAcceleration",
          "original" : 98304,
          "productID" : 153,
          "registryID" : 4294971685,
          "vendorID" : 5426
        }
      ],
      "target" : -1,
      "updatedAt" : "2026-12-09T15:10:00Z",
      "version" : 1
    }
    """

    static func record() -> RecoveryRecord {
        RecoveryRecord(
            bootSessionID: "boot-A",
            updatedAt: Date(timeIntervalSince1970: 1_796_829_000),
            devices: [
                HeldDevice(
                    registryID: 4_294_971_685,
                    key: "HIDMouseAcceleration",
                    original: 98304,
                    globalAtCapture: 98304,
                    vendorID: 5426,
                    productID: 153,
                ),
            ],
        )
    }
}
