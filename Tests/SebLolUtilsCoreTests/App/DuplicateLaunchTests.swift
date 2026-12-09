import Foundation
import SebLolUtilsCore
import Testing

@Suite("Duplicate launch")
struct DuplicateLaunchTests {

    private let early = Date(timeIntervalSinceReferenceDate: 1000)
    private let late = Date(timeIntervalSinceReferenceDate: 2000)

    @Test("Alone (the list holds only this process): keep running")
    func alone() {
        let me = AppInstance(pid: 50, launchDate: late)

        #expect(!DuplicateLaunch.shouldQuit(me: me, running: [me]))
    }

    @Test("An older copy runs: quit; a newer copy runs: keep running")
    func olderWins() {
        let me = AppInstance(pid: 50, launchDate: late)
        let older = AppInstance(pid: 40, launchDate: early)
        let newer = AppInstance(pid: 60, launchDate: late.addingTimeInterval(1))

        #expect(DuplicateLaunch.shouldQuit(me: me, running: [me, older]))
        #expect(!DuplicateLaunch.shouldQuit(me: me, running: [me, newer]))
    }

    @Test("A terminated copy does not count")
    func terminatedIgnored() {
        let me = AppInstance(pid: 50, launchDate: late)
        let dead = AppInstance(pid: 40, launchDate: early, isTerminated: true)

        #expect(!DuplicateLaunch.shouldQuit(me: me, running: [dead]))
    }

    @Test("Two copies launched together: exactly one survives (lower pid on equal or unknown dates)")
    func tieBreak() {
        let first = AppInstance(pid: 40, launchDate: early)
        let second = AppInstance(pid: 41, launchDate: early)
        let unknownA = AppInstance(pid: 70, launchDate: nil)
        let unknownB = AppInstance(pid: 71, launchDate: nil)

        #expect(!DuplicateLaunch.shouldQuit(me: first, running: [first, second]))
        #expect(DuplicateLaunch.shouldQuit(me: second, running: [first, second]))
        #expect(!DuplicateLaunch.shouldQuit(me: unknownA, running: [unknownA, unknownB]))
        #expect(DuplicateLaunch.shouldQuit(me: unknownB, running: [unknownA, unknownB]))
    }

    @Test("A copy with an unknown launch date counts as older than one with a date")
    func unknownDateIsOlder() {
        let me = AppInstance(pid: 40, launchDate: early)
        let unknown = AppInstance(pid: 90, launchDate: nil)

        #expect(DuplicateLaunch.shouldQuit(me: me, running: [me, unknown]))
        #expect(!DuplicateLaunch.shouldQuit(me: unknown, running: [me, unknown]))
    }
}
