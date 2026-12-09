import Darwin
import SebLolUtilsCore
import SebLolUtilsSystem

/// Runs before anything else is built: a second copy of the app tells the first one to show its welcome window (the
/// user probably can't find the icon) and exits at once, so the first copy keeps sole ownership of devices and
/// recovery files. The decision is `DuplicateLaunch` (Core, tested).
@MainActor
enum SingleInstanceGuard {

    static func exitIfAnotherCopyRuns(bundleID: String) {
        let instances = runningAppInstances()
        if DuplicateLaunch.shouldQuit(me: instances.me, running: instances.running) {
            DistributedReopenSignal(bundleID: bundleID).post()
            exit(0)
        }
    }
}
