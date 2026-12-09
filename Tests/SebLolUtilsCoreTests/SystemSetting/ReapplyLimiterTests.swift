import Foundation
import SebLolUtilsCore
import Testing

@Suite("Re-apply limiter")
struct ReapplyLimiterTests {

    private let start = Date(timeIntervalSinceReferenceDate: 0)

    @Test("Three re-applies per key within 60 s are allowed, the fourth is not; other keys count separately")
    func limit() {
        var sut = ReapplyLimiter<Int>()

        let first = (0 ..< 3).map { sut.allow(1, at: start.addingTimeInterval(Double($0))) }
        let fourth = sut.allow(1, at: start.addingTimeInterval(59))
        let other = sut.allow(2, at: start.addingTimeInterval(59))

        #expect(first == [true, true, true])
        #expect(!fourth)
        #expect(other)
    }

    @Test("Re-applies older than 60 s no longer count; reset forgets everything")
    func window() {
        var sut = ReapplyLimiter<Int>()
        for second in 0 ..< 3 {
            _ = sut.allow(1, at: start.addingTimeInterval(Double(second)))
        }

        let later = sut.allow(1, at: start.addingTimeInterval(70))
        _ = sut.allow(1, at: start.addingTimeInterval(70))
        _ = sut.allow(1, at: start.addingTimeInterval(70))
        let full = sut.allow(1, at: start.addingTimeInterval(71))
        sut.reset()
        let afterReset = sut.allow(1, at: start.addingTimeInterval(71))

        #expect(later)
        #expect(!full)
        #expect(afterReset)
    }
}
