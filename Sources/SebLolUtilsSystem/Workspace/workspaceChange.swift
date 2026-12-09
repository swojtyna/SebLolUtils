import AppKit
import SebLolUtilsCore

/// Maps a workspace notification to the change Core needs to build a snapshot. `app` is the notification's
/// `NSWorkspace.applicationUserInfoKey` app, already mapped to `RunningApp`.
func workspaceChange(for name: Notification.Name, app: RunningApp?) -> WorkspaceChange {
    switch name {
    case NSWorkspace.didTerminateApplicationNotification:
        .terminated(pid: app?.pid)
    case NSWorkspace.didActivateApplicationNotification:
        .activated(app)
    default:
        .other
    }
}
