import Foundation
import SebLolUtilsCore
import Testing

@Suite("Small fakes")
struct SmallFakesTests {

    @Test("ManualTimer ticks only while running")
    func manualTimer() {
        let sut = ManualTimer()
        var ticks = 0

        sut.start(every: 2) { ticks += 1 }
        sut.fire()
        sut.stop()
        sut.fire()

        #expect(ticks == 1)
        #expect(!sut.isRunning)
    }

    @Test("ManualClock moves only when advanced")
    func manualClock() {
        let sut = ManualClock()

        sut.advance(by: 61)

        #expect(sut.now == Date(timeIntervalSinceReferenceDate: 61))
    }

    @Test("Settings start with every feature off")
    func settingsDefaults() {
        let sut = InMemorySettingsStore()

        #expect(FeatureID.allCases.allSatisfy { !sut.isEnabled($0) })
        #expect(!sut.launchAtLogin)
        #expect(sut.activationPolicy == .whileFrontmost)
    }

    @Test("Login item register and unregister change the status")
    func loginItem() throws {
        let sut = FakeLoginItemService()

        try sut.register()
        let afterRegister = sut.status
        try sut.unregister()

        #expect(afterRegister == .enabled)
        #expect(sut.status == .notRegistered)
    }

    @Test("Game monitor and system events forward to subscribers")
    func forwarding() {
        let game = FakeGameMonitor()
        let system = FakeSystemEvents()
        var states: [LeagueState] = []
        var events: [SystemEvent] = []
        game.onChange = { states.append($0) }
        system.onEvent = { events.append($0) }

        game.send(.frontmost)
        system.emit(.willSleep)

        #expect(states == [LeagueState(match: .frontmost, isClientOpen: false)])
        #expect(game.state.match == .frontmost)
        #expect(events == [.willSleep])
    }

    @Test("SpyLogSink records level and message")
    func spyLogSink() {
        let sut = SpyLogSink()

        sut.log(.error, "write failed")

        #expect(sut.entries == [SpyLogSink.Entry(level: .error, message: "write failed")])
    }
}
