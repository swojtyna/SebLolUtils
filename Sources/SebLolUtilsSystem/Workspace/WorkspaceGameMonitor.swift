import AppKit
import SebLolUtilsCore

/// `GameMonitor` for League: a thin event pump. `NSWorkspace` launch/terminate/activate notifications (and wake)
/// trigger an update of the Core `LeagueStateTracker`, which also polls about once a second while GameClient runs
/// (a minimized fullscreen match posts no notification). Decisions live in Core (`RunningAppsSnapshot`,
/// `GameWindowVisibility`, `LeagueState`). Only public process metadata and the window list are read.
public final class WorkspaceGameMonitor: NSObject, GameMonitor {

    // MARK: - Properties

    public var onChange: ((LeagueState) -> Void)? {
        get { tracker.onChange }
        set { tracker.onChange = newValue }
    }

    public var state: LeagueState {
        tracker.state
    }

    private let workspace: NSWorkspace
    private let tracker: LeagueStateTracker

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared, timer: any RepeatingTimer = DispatchRepeatingTimer()) {
        self.workspace = workspace
        tracker = LeagueStateTracker(source: WorkspaceLeagueProcessSource(workspace: workspace), timer: timer)
        super.init()
        observe()
    }
}

// MARK: - Private

private extension WorkspaceGameMonitor {

    func observe() {
        let center = workspace.notificationCenter
        let names: [Notification.Name] = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didActivateApplicationNotification,
            NSWorkspace.didDeactivateApplicationNotification,
            NSWorkspace.didHideApplicationNotification,
            NSWorkspace.didUnhideApplicationNotification,
            NSWorkspace.activeSpaceDidChangeNotification,
            NSWorkspace.didWakeNotification,
        ]
        for name in names {
            center.addObserver(self, selector: #selector(workspaceChanged(_:)), name: name, object: nil)
        }
    }

    @objc func workspaceChanged(_ notification: Notification) {
        let app = (notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)
            .map(WorkspaceLeagueProcessSource.runningApp)
        tracker.update(workspaceChange(for: notification.name, app: app))
    }
}
