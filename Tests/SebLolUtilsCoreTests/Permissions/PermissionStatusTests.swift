import SebLolUtilsCore
import Testing

@Suite("Permission status from the launch read and the live read")
struct PermissionStatusTests {

    @Test(
        "Granted only when both reads grant; a grant made after launch needs a relaunch; live denial always wins",
        arguments: [
            (TCCAccess.granted, TCCAccess.granted, PermissionStatus.granted),
            (.denied, .granted, .needsRelaunch),
            (.unknown, .granted, .needsRelaunch),
            (.granted, .denied, .denied),
            (.granted, .unknown, .denied),
            (.denied, .denied, .denied),
            (.unknown, .unknown, .denied),
        ],
    )
    func status(atLaunch: TCCAccess, live: TCCAccess, expected: PermissionStatus) {
        #expect(PermissionStatus(atLaunch: atLaunch, live: live) == expected)
    }
}
