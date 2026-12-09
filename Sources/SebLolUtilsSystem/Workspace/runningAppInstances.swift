import AppKit
import SebLolUtilsCore

/// This process and every running copy with the same bundle id, from `NSRunningApplication` (public, no permission).
/// Empty `running` when the process has no bundle id (e.g. `swift run`).
@MainActor
public func runningAppInstances() -> (me: AppInstance, running: [AppInstance]) {
    let current = NSRunningApplication.current
    let running = current.bundleIdentifier.map(NSRunningApplication.runningApplications(withBundleIdentifier:)) ?? []
    let instance = { (app: NSRunningApplication) in
        AppInstance(pid: app.processIdentifier, launchDate: app.launchDate, isTerminated: app.isTerminated)
    }
    return (instance(current), running.map(instance))
}
