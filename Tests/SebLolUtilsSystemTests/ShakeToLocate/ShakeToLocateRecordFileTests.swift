import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("Shake to Locate journal file")
struct ShakeToLocateRecordFileTests {

    private let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("SebLolUtilsTests-\(UUID().uuidString)", isDirectory: true)

    @Test("A file written by an older version (no savedAt) still loads, with no date")
    func undatedFileLoads() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let json = #"{"bootSessionID":"boot-A","original":"enabled","version":1}"#
        try Data(json.utf8).write(to: directory.appendingPathComponent("shake.json"))
        let sut = JSONFileJournal<ShakeToLocateRecord>(directory: directory, fileName: "shake.json")

        let loaded = sut.load()

        #expect(loaded == .record(ShakeToLocateRecord(bootSessionID: "boot-A", original: .enabled)))
        try? FileManager.default.removeItem(at: directory)
    }

    @Test("savedAt round-trips")
    func datedRoundTrip() throws {
        let sut = JSONFileJournal<ShakeToLocateRecord>(directory: directory, fileName: "shake.json")
        let record = ShakeToLocateRecord(
            bootSessionID: "boot-A",
            original: .absent,
            savedAt: Date(timeIntervalSince1970: 1_796_829_000),
        )

        try sut.save(record)

        #expect(sut.load() == .record(record))
        try? FileManager.default.removeItem(at: directory)
    }
}
