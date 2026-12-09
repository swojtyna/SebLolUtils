import Darwin
import SebLolUtilsCore
import SebLolUtilsSystem

/// Runs before anything else is built: a second copy of the app exits at once, without activating anything, so the
/// first copy keeps sole ownership of devices and recovery files. The decision is `DuplicateLaunch` (Core, tested).
@MainActor
enum SingleInstanceGuard {

    static func exitIfAnotherCopyRuns() {
        let instances = runningAppInstances()
        if DuplicateLaunch.shouldQuit(me: instances.me, running: instances.running) {
            exit(0)
        }
    }
}
