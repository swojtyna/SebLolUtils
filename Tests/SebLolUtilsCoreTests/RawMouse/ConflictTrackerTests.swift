import Foundation
import SebLolUtilsCore
import Testing

@Suite("Conflict tracker")
struct ConflictTrackerTests {

    private let start = Date(timeIntervalSinceReferenceDate: 0)

    @Test("Three rewrites go ahead; the fourth within 60 s stops and reverts to the entry before the first")
    func fourthRewriteStops() {
        var sut = ConflictTracker()
        let outcomes = (0 ..< 4).map { sut.registerRewrite(of: entry(original: Int32(1_000 + $0)), at: at($0 * 5)) }

        #expect(outcomes.prefix(3).allSatisfy { $0 == .rewrite })
        #expect(outcomes.last == .stop(revertTo: entry(original: 1_000)))
        #expect(sut.isConflicted(entry(original: 0).deviceID))
        #expect(sut.firstConflicted(in: [entry(original: 7)]) == entry(original: 7))
    }

    @Test("Forget and reset clear the conflict")
    func forgetAndReset() {
        var sut = ConflictTracker()
        (0 ..< 4).forEach { _ = sut.registerRewrite(of: entry(original: 1), at: at($0)) }
        var reset = sut

        sut.forget(entry(original: 1).deviceID)
        reset.reset()

        #expect(!sut.isConflicted(entry(original: 1).deviceID))
        #expect(reset == ConflictTracker())
        #expect(sut.registerRewrite(of: entry(original: 1), at: at(5)) == .rewrite)
    }
}

// MARK: - Private

private extension ConflictTrackerTests {

    func entry(original: Int32) -> HeldDevice {
        HeldDevice(registryID: 1, key: "HIDMouseAcceleration", original: original, globalAtCapture: nil, name: "M")
    }

    func at(_ seconds: Int) -> Date {
        start.addingTimeInterval(TimeInterval(seconds))
    }
}
