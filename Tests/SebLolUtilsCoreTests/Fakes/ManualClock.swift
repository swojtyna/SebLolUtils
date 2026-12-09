import Foundation
import SebLolUtilsCore

final class ManualClock: SebLolUtilsCore.Clock {

    private(set) var now: Date

    init(now: Date = Date(timeIntervalSinceReferenceDate: 0)) {
        self.now = now
    }

    func advance(by seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
    }
}
