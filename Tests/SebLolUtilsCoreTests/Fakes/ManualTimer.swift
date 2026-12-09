import Foundation
import SebLolUtilsCore

/// Timer that ticks only when the test calls `fire()`.
final class ManualTimer: RepeatingTimer {

    private(set) var interval: TimeInterval?
    private var tick: (@MainActor () -> Void)?

    var isRunning: Bool {
        tick != nil
    }

    func start(every interval: TimeInterval, _ tick: @escaping @MainActor () -> Void) {
        self.interval = interval
        self.tick = tick
    }

    func stop() {
        interval = nil
        tick = nil
    }

    func fire() {
        tick?()
    }
}
