import AppKit
import SebLolUtilsCore

/// `DockRestarter` that sends SIGTERM to the running Dock (what `killall Dock` does); launchd starts it again and it
/// reads its preferences.
public final class SignalDockRestarter: DockRestarter {

    private let logger: any LogSink

    // MARK: - Lifecycle

    public init(logger: any LogSink) {
        self.logger = logger
    }

    // MARK: - DockRestarter

    public func restartDock() {
        let docks = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock")
        guard !docks.isEmpty else {
            logger.log(.error, "Hot Corners: no running Dock to restart")
            return
        }
        for dock in docks where kill(dock.processIdentifier, SIGTERM) != 0 {
            logger.log(.error, "Hot Corners: could not restart the Dock (errno \(errno))")
        }
    }
}
