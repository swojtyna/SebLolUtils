import AppKit
import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Workspace notification to change")
struct WorkspaceChangeMappingTests {

    private let app = RunningApp(pid: 42, bundleID: "com.example.app")

    @Test("Terminate carries the pid of the app that quit")
    func terminated() {
        #expect(workspaceChange(for: NSWorkspace.didTerminateApplicationNotification, app: app) == .terminated(pid: 42))
    }

    @Test("Terminate without an app carries no pid")
    func terminatedWithoutApp() {
        let change = workspaceChange(for: NSWorkspace.didTerminateApplicationNotification, app: nil)

        #expect(change == .terminated(pid: nil))
    }

    @Test("Activate carries the app that became active")
    func activated() {
        #expect(workspaceChange(for: NSWorkspace.didActivateApplicationNotification, app: app) == .activated(app))
        #expect(workspaceChange(for: NSWorkspace.didActivateApplicationNotification, app: nil) == .activated(nil))
    }

    @Test(
        "Launch, deactivate and wake take the process list as it is",
        arguments: [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didDeactivateApplicationNotification,
            NSWorkspace.didWakeNotification,
        ],
    )
    func other(name: Notification.Name) {
        #expect(workspaceChange(for: name, app: app) == .other)
    }
}
