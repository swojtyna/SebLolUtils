import Foundation
import SebLolUtilsCore
import Testing

@Suite("In-memory Raw Mouse journal")
struct FakeRawMouseJournalTests {

    @Test("Save then clear is recorded in order on the shared log")
    func saveThenClear() throws {
        let log = FakeCallLog()
        let devices = FakePointerDeviceService(log: log)
        let sut = FakeRawMouseJournal(log: log)
        let record = RecoveryRecord(bootSessionID: "boot-1", updatedAt: Date(timeIntervalSince1970: 0), devices: [])
        let id = PointerDeviceID(registryID: 1)

        try sut.save(record)
        _ = devices.setAcceleration(-1, of: id)
        try sut.clear()

        #expect(log.calls == [.save(record), .write(-1, id), .clear])
        #expect(sut.load() == JournalLoadResult<RecoveryRecord>.none)
    }

    @Test("A failing save throws and keeps the previous state")
    func failingSave() {
        let sut = FakeRawMouseJournal(stored: .corrupt)
        sut.failSaves = true
        let record = RecoveryRecord(bootSessionID: "boot-1", updatedAt: Date(timeIntervalSince1970: 0), devices: [])

        #expect(throws: FakeError.self) { try sut.save(record) }
        #expect(sut.load() == .corrupt)
    }
}
