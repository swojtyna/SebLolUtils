import SebLolUtilsCore
import Testing

/// Input Monitoring changes while the app runs: a tap is only ever created while the grant reads granted, and a fresh
/// one after each new grant (a tap macOS refused never starts working by itself).
@MainActor
@Suite("Cursor Lock: Input Monitoring changes while running")
struct CursorLockPermissionTests {

    @Test("Revoked while locked: the tap goes; granted again: a new tap is created and locks")
    func revokeThenGrant() {
        let ports = CursorLockPorts()
        let sut = CursorLockFeature(environment: ports.environment)
        sut.launch(CursorLockFixture.match)
        var revoked = CursorLockFixture.match
        revoked.hasPermissions = false

        sut.reconcile(revoked)
        let runningWhileRevoked = ports.tap.isRunning
        sut.reconcile(CursorLockFixture.match)

        #expect(!runningWhileRevoked)
        #expect(ports.tap.startCount == 2)
        #expect(ports.tap.clamp == CursorLockFixture.windowClamp)
    }
}
