import SebLolUtilsCore
import Testing

@Suite("Raw mouse diagnostics")
struct RawMouseDiagnosticsTests {

    private let mouse = PointerDevice(
        id: PointerDeviceID(registryID: 9),
        name: "Jane's Mouse",
        vendorID: 0x5AC,
        productID: 0x269,
    )
    private let bare = PointerDevice(id: PointerDeviceID(registryID: 10), name: "Mouse")

    @Test("Lists status, notice, system value and every mouse with its value")
    func fullText() {
        let sut = RawMouseDiagnostics(
            isEnabled: true,
            status: .active(deviceCount: 1),
            notice: nil,
            systemAcceleration: 45_056,
            devices: [DeviceReading(device: mouse, acceleration: -1), DeviceReading(device: bare, acceleration: nil)],
        )

        #expect(sut.lines == [
            "Raw Mouse: on, status active on 1 device(s)",
            "Recovery notice: none",
            "System acceleration: 45056",
            "Mice: 2",
            "  1. vendor 0x05AC product 0x0269 HIDMouseAcceleration = -1",
            "  2. vendor ? product ? HIDMouseAcceleration = unreadable",
        ])
    }

    @Test("Never includes device names, also not from a conflict status")
    func noDeviceNames() {
        let sut = RawMouseDiagnostics(
            isEnabled: true,
            status: .conflict(deviceName: "Jane's Mouse", suspectedApps: ["LinearMouse"]),
            notice: .restoredAfterCrash,
            systemAcceleration: nil,
            devices: [DeviceReading(device: mouse, acceleration: 0)],
        )

        let text = sut.lines.joined(separator: "\n")

        #expect(!text.contains("Jane"))
        #expect(text.contains("status conflict, suspected: LinearMouse"))
        #expect(text.contains("Recovery notice: restored after crash"))
        #expect(text.contains("System acceleration: unreadable"))
    }
}
