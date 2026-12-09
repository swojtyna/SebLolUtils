import SebLolUtilsCore
import Testing

@Suite("Fake pointer device service")
struct FakePointerDeviceServiceTests {

    @Test("A successful write changes the value and is logged")
    func successfulWrite() {
        let id = PointerDeviceID(registryID: 1)
        let log = FakeCallLog()
        let sut = FakePointerDeviceService(values: [id: 98_304], log: log)

        let landed = sut.setAcceleration(-1, of: id)

        #expect(landed)
        #expect(sut.acceleration(of: id) == -1)
        #expect(log.calls == [.write(-1, id)])
    }

    @Test("A failing write keeps the old value but is still logged")
    func failingWrite() {
        let id = PointerDeviceID(registryID: 1)
        let sut = FakePointerDeviceService(values: [id: 98_304])
        sut.failWrites = [id]

        let landed = sut.setAcceleration(-1, of: id)

        #expect(!landed)
        #expect(sut.acceleration(of: id) == 98_304)
        #expect(sut.writes == [.write(-1, id)])
    }

    @Test("Unknown and unreadable devices read as nil")
    func unreadable() {
        let gone = PointerDeviceID(registryID: 2)
        let sut = FakePointerDeviceService(values: [gone: nil])

        #expect(sut.acceleration(of: gone) == nil)
        #expect(sut.acceleration(of: PointerDeviceID(registryID: 3)) == nil)
    }

    @Test("emit forwards the event to the subscriber")
    func emitForwards() {
        let id = PointerDeviceID(registryID: 4)
        let sut = FakePointerDeviceService()
        var received: [PointerDeviceEvent] = []
        sut.onEvent = { received.append($0) }

        sut.emit(.removed(id))

        #expect(received == [.removed(id)])
    }
}
