import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Pointer device tracker")
struct PointerDeviceTrackerTests {

    @Test("Same list yields no events; a renamed device with the same id is not an event")
    func unchanged() {
        var sut = PointerDeviceTracker(known: [Self.device(1), Self.device(2)])
        let renamed = PointerDevice(id: PointerDeviceID(registryID: 1), name: "Other")

        #expect(sut.scanned([Self.device(1), Self.device(2)]).isEmpty)
        #expect(sut.scanned([renamed, Self.device(2)]).isEmpty)
    }

    @Test("P3. An empty enumeration (CopyServices nil) is unknown: no events")
    func emptyScan() {
        var sut = PointerDeviceTracker(known: [Self.device(1)], alwaysCountsMisses: true)

        let events = (0 ..< 5).flatMap { _ in sut.scanned([]) }

        #expect(events.isEmpty)
    }

    @Test("New devices are added in list order; missing ones are not removed without a termination")
    func additionsOnly() {
        var sut = PointerDeviceTracker(known: [Self.device(1), Self.device(2)])

        let events = (0 ..< 4).flatMap { _ in sut.scanned([Self.device(2), Self.device(3), Self.device(4)]) }

        #expect(events == [.added(Self.device(3)), .added(Self.device(4))])
    }

    @Test("A partial list that heals emits nothing")
    func partialListHeals() {
        var sut = PointerDeviceTracker(known: [Self.device(1), Self.device(2)], alwaysCountsMisses: true)

        let events = sut.scanned([Self.device(2)]) + sut.scanned([Self.device(2)]) + sut.scanned(Self.both)

        #expect(events.isEmpty)
    }

    @Test("A mapped termination removes that known service only, once")
    func mappedTermination() {
        var sut = PointerDeviceTracker(known: Self.both)

        let events = sut.terminated(registryIDs: [2, 99], unmapped: false)
        let again = sut.terminated(registryIDs: [2], unmapped: false) + sut.scanned([Self.device(1)])

        #expect(events == [.removed(PointerDeviceID(registryID: 2))])
        #expect(again.isEmpty)
    }

    @Test("Polling or an unmapped termination: removed after 3 consecutive non-empty scans without it")
    func missedScans() {
        var polling = PointerDeviceTracker(known: Self.both, alwaysCountsMisses: true)
        var watched = PointerDeviceTracker(known: Self.both)

        let pollEvents = (0 ..< 3).map { _ in polling.scanned([Self.device(2)]) }
        let unmapped = watched.terminated(registryIDs: [], unmapped: true)
        let watchEvents = (0 ..< 3).map { _ in watched.scanned([Self.device(2)]) }

        #expect(pollEvents == [[], [], [.removed(PointerDeviceID(registryID: 1))]])
        #expect(unmapped.isEmpty)
        #expect(watchEvents == pollEvents)
    }

    @Test("An unmapped termination stops counting misses once nothing is missing")
    func unmappedSettles() {
        var sut = PointerDeviceTracker(known: Self.both)
        _ = sut.terminated(registryIDs: [], unmapped: true)
        _ = sut.scanned(Self.both)

        let events = (0 ..< 3).flatMap { _ in sut.scanned([Self.device(2)]) }

        #expect(events.isEmpty)
    }
}

private extension PointerDeviceTrackerTests {

    static let both = [device(1), device(2)]

    static func device(_ id: UInt64) -> PointerDevice {
        PointerDevice(id: PointerDeviceID(registryID: id), name: "Mouse \(id)")
    }
}
