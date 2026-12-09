import Foundation
import SebLolUtilsCore
import Testing

@Suite("Write retry backoff")
struct WriteRetryBackoffTests {

    private let id = PointerDeviceID(registryID: 1)
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    @Test("Delays double from 2 s and stop growing at 60 s; only the first failure is reported")
    func delays() {
        var sut = WriteRetryBackoff()
        var now = start
        var delays: [TimeInterval] = []
        var firsts: [Bool] = []

        for _ in 0 ..< 7 {
            firsts.append(sut.recordFailure(of: id, at: now))
            let next = (1 ... 120).first { sut.canAttempt(id, at: now.addingTimeInterval(TimeInterval($0))) } ?? 0
            delays.append(TimeInterval(next))
            now = now.addingTimeInterval(TimeInterval(next))
        }

        #expect(delays == [2, 4, 8, 16, 32, 60, 60])
        #expect(firsts == [true, false, false, false, false, false, false])
    }

    @Test("Success and reset allow an attempt at once")
    func successAndReset() {
        var sut = WriteRetryBackoff()
        sut.recordFailure(of: id, at: start)
        var reset = sut

        sut.recordSuccess(of: id)
        reset.reset()

        #expect(sut.canAttempt(id, at: start))
        #expect(reset.canAttempt(id, at: start))
    }
}
