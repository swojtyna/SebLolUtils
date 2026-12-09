import Dispatch
import Foundation
import SebLolUtilsCore

/// `RepeatingTimer` on the main queue. `start` replaces a running timer; the first tick comes after one interval.
public final class DispatchRepeatingTimer: RepeatingTimer {

    // MARK: - Properties

    private var source: DispatchSourceTimer?

    public var isRunning: Bool {
        source != nil
    }

    // MARK: - Lifecycle

    public init() {}

    // MARK: - RepeatingTimer

    public func start(every interval: TimeInterval, _ tick: @escaping @MainActor () -> Void) {
        stop()
        let timer = DispatchSource.makeTimerSource(queue: .main)
        let nanoseconds = Int(max(interval, 0.001) * 1_000_000_000)
        timer.schedule(
            deadline: .now() + .nanoseconds(nanoseconds),
            repeating: .nanoseconds(nanoseconds),
            leeway: .nanoseconds(nanoseconds / 10),
        )
        timer.setEventHandler {
            MainActor.assumeIsolated { tick() }
        }
        source = timer
        timer.resume()
    }

    public func stop() {
        source?.cancel()
        source = nil
    }
}
