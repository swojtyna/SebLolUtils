import SebLolUtilsCore
import Testing

@Suite("Permission status from the raw macOS checks")
struct PermissionStatusTests {

    @Test(
        "Accessibility: the live HID check decides; a live grant the cached preflight misses needs a relaunch",
        arguments: [
            (TCCAccess.granted, true, true, PermissionStatus.granted),
            (.granted, false, true, .granted),
            (.granted, true, false, .needsRelaunch),
            (.granted, false, false, .needsRelaunch),
            (.denied, true, true, .denied),
            (.denied, true, false, .denied),
            (.denied, false, false, .denied),
            (.unknown, false, true, .granted),
            (.unknown, true, false, .needsRelaunch),
            (.unknown, false, false, .denied),
        ],
    )
    func accessibility(postEventAccess: TCCAccess, isTrusted: Bool, canPost: Bool, expected: PermissionStatus) {
        let status = PermissionStatus(
            postEventAccess: postEventAccess,
            isProcessTrusted: isTrusted,
            canPostEvents: canPost,
        )

        #expect(status == expected)
    }

    @Test(
        "Input Monitoring: the live HID check decides; the cached preflight counts only without an entry",
        arguments: [
            (TCCAccess.granted, false, PermissionStatus.granted),
            (.granted, true, .granted),
            (.denied, true, .denied),
            (.denied, false, .denied),
            (.unknown, true, .granted),
            (.unknown, false, .denied),
        ],
    )
    func inputMonitoring(listenEventAccess: TCCAccess, canListen: Bool, expected: PermissionStatus) {
        #expect(PermissionStatus(listenEventAccess: listenEventAccess, canListenEvents: canListen) == expected)
    }
}
