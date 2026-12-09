import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Pointer device list diff")
struct PointerDeviceChangesTests {

    @Test("Same list yields no events")
    func unchanged() {
        let devices = [Self.device(1), Self.device(2)]

        #expect(pointerDeviceChanges(from: devices, to: devices).isEmpty)
    }

    @Test("Removals come before additions, in list order")
    func replug() {
        let events = pointerDeviceChanges(
            from: [Self.device(1), Self.device(2)],
            to: [Self.device(2), Self.device(3), Self.device(4)],
        )

        #expect(events == [
            .removed(PointerDeviceID(registryID: 1)),
            .added(Self.device(3)),
            .added(Self.device(4)),
        ])
    }

    @Test("A renamed device with the same id is not an event")
    func sameIDNewName() {
        let renamed = PointerDevice(id: PointerDeviceID(registryID: 1), name: "Other")

        #expect(pointerDeviceChanges(from: [Self.device(1)], to: [renamed]).isEmpty)
    }
}

private extension PointerDeviceChangesTests {

    static func device(_ id: UInt64) -> PointerDevice {
        PointerDevice(id: PointerDeviceID(registryID: id), name: "Mouse \(id)")
    }
}
