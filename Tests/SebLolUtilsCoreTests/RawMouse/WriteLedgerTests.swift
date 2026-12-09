import SebLolUtilsCore
import Testing

@Suite("Write ledger")
struct WriteLedgerTests {

    private let first = HeldDevice(registryID: 1, key: "k", original: 10, globalAtCapture: 10)
    private let second = HeldDevice(registryID: 2, key: "k", original: 20, globalAtCapture: 20)

    @Test("A written device without a held entry awaits restore until settled")
    func awaitsUntilSettled() {
        var sut = WriteLedger()
        sut.wrote(first)
        sut.wrote(second)

        let before = sut.awaitingRestore(present: [second.deviceID, first.deviceID], held: [second.deviceID])
        sut.settled(first.deviceID)
        let after = sut.awaitingRestore(present: [first.deviceID], held: [])

        #expect(before == [first])
        #expect(after.isEmpty)
        #expect(sut.entry(for: first.deviceID) == first)
    }

    @Test("Only missed-scan drops of unrestored devices stay in the record")
    func recordKeepsInferredDrops() {
        var sut = WriteLedger()
        sut.wrote(first)
        sut.wrote(second)

        sut.lostTrack(of: first.deviceID, keepInRecord: true)
        sut.lostTrack(of: second.deviceID, keepInRecord: false)
        let kept = sut.recordedEntries(excluding: [])
        let whileHeld = sut.recordedEntries(excluding: [first.deviceID])
        sut.settled(first.deviceID)

        #expect(kept == [first])
        #expect(whileHeld.isEmpty)
        #expect(sut.recordedEntries(excluding: []).isEmpty)
    }

    @Test("Update replaces only a known entry")
    func update() {
        var sut = WriteLedger()
        sut.wrote(first)
        var reverted = first
        reverted.original = 99

        sut.update(reverted)
        sut.update(second)

        #expect(sut.entry(for: first.deviceID) == reverted)
        #expect(sut.entry(for: second.deviceID) == nil)
    }
}
