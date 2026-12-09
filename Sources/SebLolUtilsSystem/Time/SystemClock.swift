import Foundation
import SebLolUtilsCore

/// Monotonic `WallClock`: the wall time at creation plus `ContinuousClock` elapsed time (counts sleep, ignores
/// wall-clock adjustments), so time windows never jump backwards.
nonisolated public final class SystemClock: WallClock, Sendable {

    // MARK: - Properties

    private let startDate: Date
    private let startInstant: ContinuousClock.Instant

    public var now: Date {
        let elapsed = startInstant.duration(to: .now)
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) * 1e-18
        return startDate.addingTimeInterval(seconds)
    }

    // MARK: - Lifecycle

    public init() {
        startDate = Date()
        startInstant = .now
    }
}
