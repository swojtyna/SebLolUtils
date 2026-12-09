import Foundation
import SebLolUtilsSystem
import Testing

@Suite("System clock")
struct SystemClockTests {

    @Test("Starts at wall time and never goes backwards")
    func monotonic() {
        let before = Date()
        let sut = SystemClock()

        let first = sut.now
        let second = sut.now

        #expect(abs(first.timeIntervalSince(before)) < 1)
        #expect(second >= first)
    }
}
