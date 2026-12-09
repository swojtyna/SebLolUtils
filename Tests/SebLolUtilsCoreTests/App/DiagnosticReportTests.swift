import SebLolUtilsCore
import Testing

@Suite("Diagnostic report")
struct DiagnosticReportTests {

    private let info = AppInfo(
        version: "0.1.0",
        build: "7",
        osVersion: "Version 26.7 (Build 25H12)",
        architecture: "arm64",
    )
    private let mouse = PointerDevice(
        id: PointerDeviceID(registryID: 9),
        name: "Jane's Mouse",
        vendorID: 0x5AC,
        productID: 0x269,
    )
    private let bare = PointerDevice(id: PointerDeviceID(registryID: 10), name: "Mouse")
    private let expected = """
    SebLolUtils 0.1.0 (7)
    macOS: Version 26.7 (Build 25H12), arm64
    Raw Mouse: on, status active on 1 device(s)
    Policy: whileFrontmost
    League: match frontmost, client open
    Launch at Login: requires approval, last change failed
    Recovery notice: none
    System acceleration: 45056
    Mice: 2
      1. vendor 0x05AC product 0x0269 HIDMouseAcceleration = -1
      2. vendor ? product ? HIDMouseAcceleration = unreadable

    """

    @Test("Lists versions, statuses and every mouse with its value")
    func fullText() {
        let sut = DiagnosticReport(
            info: info,
            state: AppState(
                league: LeagueState(match: .frontmost, isClientOpen: true),
                isRawMouseEnabled: true,
                rawMouseStatus: .active(deviceCount: 1),
                loginItemStatus: .requiresApproval,
                loginItemFailed: true,
            ),
            policy: .whileFrontmost,
            systemAcceleration: 45_056,
            devices: [DeviceReading(device: mouse, acceleration: -1), DeviceReading(device: bare, acceleration: nil)],
        )

        #expect(sut.text == expected)
    }

    @Test("Never includes device names, also not from a conflict status")
    func noDeviceNames() {
        let state = AppState(
            isRawMouseEnabled: true,
            rawMouseStatus: .conflict(deviceName: "Jane's Mouse", suspectedApps: ["LinearMouse"]),
            recoveryNotice: .restoredAfterCrash,
        )
        let sut = DiagnosticReport(
            info: info,
            state: state,
            policy: .whileRunning,
            systemAcceleration: nil,
            devices: [DeviceReading(device: mouse, acceleration: 0)],
        )

        #expect(!sut.text.contains("Jane"))
        #expect(sut.text.contains("status conflict, suspected: LinearMouse"))
        #expect(sut.text.contains("Recovery notice: restored after crash"))
        #expect(sut.text.contains("System acceleration: unreadable"))
    }
}
