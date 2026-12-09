import SebLolUtilsCore
import Testing

@Suite("Permission relaunch")
struct PermissionRelaunchTests {

    private let restore = FeatureDescriptor(id: .cursorRestore, title: "Restore", permissions: [.accessibility])
    private let lock = FeatureDescriptor(id: .cursorLock, title: "Lock", permissions: [.inputMonitoring])

    @Test("Launch arguments carry the permissions and read back")
    func argumentsRoundTrip() {
        let arguments = PermissionRelaunch.arguments(for: [.inputMonitoring, .accessibility])

        #expect(arguments == ["--relaunched-for-permissions", "accessibility,inputMonitoring"])
        #expect(PermissionRelaunch.permissions(in: ["/app"] + arguments) == [.accessibility, .inputMonitoring])
        #expect(PermissionRelaunch.arguments(for: []).isEmpty)
    }

    @Test(
        "Missing, empty or unknown values read as nothing tried",
        arguments: [
            [String](),
            ["/app"],
            ["/app", "--relaunched-for-permissions"],
            ["/app", "--relaunched-for-permissions", "camera"],
        ],
    )
    func readsNothing(arguments: [String]) {
        #expect(PermissionRelaunch.permissions(in: arguments).isEmpty)
    }

    @Test("An enabled feature waiting only for a relaunch-pending grant relaunches for it")
    func relaunchesForPendingGrant() {
        let rows = [waiting(restore, relaunch: [.accessibility])]

        #expect(PermissionRelaunch.permissions(toRelaunchFor: rows, after: []) == [.accessibility])
    }

    @Test("A grant already relaunched for never relaunches again: no loop")
    func noLoop() {
        let rows = [waiting(restore, relaunch: [.accessibility])]

        #expect(PermissionRelaunch.permissions(toRelaunchFor: rows, after: [.accessibility]) == nil)
    }

    @Test("A new grant after an earlier relaunch relaunches again, carrying both")
    func newGrantAfterEarlierRelaunch() {
        let rows = [waiting(lock, relaunch: [.inputMonitoring])]

        #expect(PermissionRelaunch.permissions(toRelaunchFor: rows, after: [.accessibility])
            == [.accessibility, .inputMonitoring])
    }

    @Test("Still waiting for a grant, or the feature off: no relaunch")
    func nothingToFinish() {
        let stillDenied = [waiting(restore, relaunch: [])]
        let off = [
            FeatureRowState(
                descriptor: restore,
                isEnabled: false,
                missingPermissions: [.accessibility],
                relaunchPermissions: [.accessibility],
            ),
        ]

        #expect(PermissionRelaunch.permissions(toRelaunchFor: stillDenied, after: []) == nil)
        #expect(PermissionRelaunch.permissions(toRelaunchFor: off, after: []) == nil)
    }

    private func waiting(_ descriptor: FeatureDescriptor, relaunch: [Permission]) -> FeatureRowState {
        FeatureRowState(
            descriptor: descriptor,
            isEnabled: true,
            missingPermissions: Array(descriptor.permissions),
            relaunchPermissions: relaunch,
        )
    }
}
