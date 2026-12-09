import SebLolUtilsCore
import Testing

@Suite("Missed scan counter")
struct MissedScanCounterTests {

    private let held = PointerDeviceID(registryID: 1)
    private let other = PointerDeviceID(registryID: 2)

    @Test("Gone only on the third non-empty scan in a row without the device")
    func goneAfterThree() {
        var sut = MissedScanCounter()

        let results = (0 ..< 3).map { _ in sut.record(scan: [other], tracked: [held, other]) }

        #expect(results == [[], [], [held]])
    }

    @Test("Empty scans count for nothing; a sighting resets the count")
    func emptyAndSightings() {
        var sut = MissedScanCounter()

        _ = sut.record(scan: [other], tracked: [held])
        _ = sut.record(scan: [other], tracked: [held])
        let empty = (0 ..< 5).map { _ in sut.record(scan: [], tracked: [held]) }
        _ = sut.record(scan: [held], tracked: [held])
        let afterSighting = sut.record(scan: [other], tracked: [held])

        #expect(empty == Array(repeating: [], count: 5))
        #expect(afterSighting.isEmpty)
    }

    @Test("Forget resets one device")
    func forget() {
        var sut = MissedScanCounter()
        _ = sut.record(scan: [other], tracked: [held])
        _ = sut.record(scan: [other], tracked: [held])

        sut.forget(held)

        #expect(sut.record(scan: [other], tracked: [held]).isEmpty)
    }
}
