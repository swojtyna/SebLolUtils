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
    /// Where feature journals live (`<feature-id>-recovery.json`).
    let journalDirectory: URL

    // MARK: - Public

    /// The boot session for journal records; read from the source, so no throwaway fan-out child is made for it.
    var bootSessionID: String {
        systemEvents.bootSessionID
    }

    func logger(category: String) -> any LogSink {
        OSLogSink(subsystem: bundleID, category: category)
    }
}
