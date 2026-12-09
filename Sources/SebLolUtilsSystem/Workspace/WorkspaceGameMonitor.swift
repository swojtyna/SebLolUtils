import AppKit
import SebLolUtilsCore

/// `GameMonitor` for League from `NSWorkspace` launch/terminate/activate notifications. The state is
/// recomputed from the whole process list on every event (and on wake), so it follows the process list, not
/// launch/terminate counts: two instances of the game behave correctly. Only public process metadata is read.
public final class WorkspaceGameMonitor: NSObject, GameMonitor {

    // MARK: - Properties

    public var onChange: ((LeagueState) -> Void)?
    public private(set) var state = LeagueState(match: .notRunning, isClientOpen: false)
    private let workspace: NSWorkspace

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
        super.init()
        state = LeagueState(snapshot: makeSnapshot(excluding: nil))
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
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        let snapshot = switch notification.name {
        case NSWorkspace.didTerminateApplicationNotification:
            makeSnapshot(excluding: app?.processIdentifier)
        case NSWorkspace.didActivateApplicationNotification:
            makeSnapshot(excluding: nil, activated: app)
        default:
            makeSnapshot(excluding: nil)
        }
        let newState = LeagueState(snapshot: snapshot)
        guard newState != state else { return }
        state = newState
        onChange?(newState)
    }

    /// `runningApplications` may still list the app that just terminated, so it is excluded by pid. The app named by
    /// an activation notification is taken as frontmost even if `frontmostApplication` has not caught up yet.
    func makeSnapshot(excluding terminatedPID: pid_t?, activated: NSRunningApplication? = nil) -> RunningAppsSnapshot {
        let alive = workspace.runningApplications.filter {
            !$0.isTerminated && $0.processIdentifier != terminatedPID
        }
        let frontmost = (activated ?? workspace.frontmostApplication).flatMap { app in
            app.isTerminated || app.processIdentifier == terminatedPID ? nil : app.bundleIdentifier
        }
        return RunningAppsSnapshot(
            runningBundleIDs: alive.compactMap(\.bundleIdentifier),
            frontmostBundleID: frontmost,
        )
    }
}
