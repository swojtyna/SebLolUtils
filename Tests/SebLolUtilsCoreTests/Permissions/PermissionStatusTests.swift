import SebLolUtilsCore
import Testing

@Suite("Accessibility status from the two macOS checks")
struct PermissionStatusTests {

    @Test(
        "Trusted but not yet postable needs a relaunch; postable is granted",
        arguments: [
            (true, true, PermissionStatus.granted),
            (false, true, .granted),
            (true, false, .needsRelaunch),
            (false, false, .denied),
        ],
    )
    func table(isTrusted: Bool, canPost: Bool, expected: PermissionStatus) {
        #expect(PermissionStatus(isProcessTrusted: isTrusted, canPostEvents: canPost) == expected)
    }
}
