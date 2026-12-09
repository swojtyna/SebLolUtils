import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem

/// System adapters every feature may share, built once by `AppModel`. A feature's assembly takes what it needs and
/// builds its own adapters (device services, journals) next to it.
struct SharedAdapters {

    let bundleID: String
    let game: any GameMonitor
    /// Ask it for a child per consumer; never take the real source's `onEvent`.
    let systemEvents: SystemEventsFanout
    /// Ask it for a lease per feature.
    let termination: TerminationLeases
    let clock: any WallClock
    /// Where boot-scoped feature journals live (`<feature-id>-recovery.json`); the per-user temp dir when Application
    /// Support cannot be resolved, which survives a crash within the same boot.
    let journalDirectory: URL
    /// Application Support only, for journals of settings that survive a reboot (Hot Corners, Shake to Locate). nil
    /// when it cannot be resolved: those features then stay off with a warning instead of a temp dir a reboot wipes.
    let persistentJournalDirectory: URL?

    // MARK: - Public

    /// The boot session for journal records; read from the source, so no throwaway fan-out child is made for it.
    var bootSessionID: String {
        systemEvents.bootSessionID
    }

    func logger(category: String) -> any LogSink {
        OSLogSink(subsystem: bundleID, category: category)
    }
}
