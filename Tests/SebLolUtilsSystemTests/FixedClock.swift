import Foundation
import SebLolUtilsCore

/// A `WallClock` that always reads the same instant.
final class FixedClock: WallClock {

    let now: Date

    init(now: Date) {
        self.now = now
    }
}
