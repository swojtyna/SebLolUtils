import AppKit
import SebLolUtilsCore

/// `GameMonitor` for League from `NSWorkspace` launch/terminate/activate notifications: a thin event pump. Every event
/// (and wake) maps the process list to `RunningApp`s; the decisions live in Core (`RunningAppsSnapshot`,
/// `LeagueState`). Only public process metadata is read.
public final class WorkspaceGameMonitor: NSObject, GameMonitor {

    // MARK: - Properties

    public var onChange: ((LeagueState) -> Void)?
    public private(set) var state = LeagueState(match: .notRunning, isClientOpen: false)
    private let workspace: NSWorkspace

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
        super.init()
        state = LeagueState(snapshot: makeSnapshot(.other))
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
            NSWorkspace.didWakeNotification,
        ]
        for name in names {
            center.addObserver(self, selector: #selector(workspaceChanged(_:)), name: name, object: nil)
        }
    }

    @objc func workspaceChanged(_ notification: Notification) {
        let app = (notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication).map(runningApp)
        let change: WorkspaceChange = switch notification.name {
        case NSWorkspace.didTerminateApplicationNotification:
            .terminated(pid: app?.pid)
        case NSWorkspace.didActivateApplicationNotification:
            .activated(app)
        default:
            .other
        }
        let newState = LeagueState(snapshot: makeSnapshot(change))
        guard newState != state else { return }
        state = newState
        onChange?(newState)
    }

    func makeSnapshot(_ change: WorkspaceChange) -> RunningAppsSnapshot {
        RunningAppsSnapshot(
            running: workspace.runningApplications.map(runningApp),
            frontmost: workspace.frontmostApplication.map(runningApp),
            change: change,
        )
    }

    func runningApp(_ app: NSRunningApplication) -> RunningApp {
        RunningApp(pid: app.processIdentifier, bundleID: app.bundleIdentifier, isTerminated: app.isTerminated)
    }
}
