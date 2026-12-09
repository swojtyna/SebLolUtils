import SebLolUtilsCore
import Testing

@Suite("System events fan-out")
struct SystemEventsFanoutTests {

    @Test("Every child hears every event, in the order the children were made")
    func broadcast() {
        let source = FakeSystemEvents()
        let sut = makeSUT(source)
        let first = sut.child()
        let second = sut.child()
        var heard: [String] = []
        first.onEvent = { heard.append("first \($0)") }
        second.onEvent = { heard.append("second \($0)") }

        source.emit(.willSleep)
        source.emit(.didWake)

        #expect(heard == ["first willSleep", "second willSleep", "first didWake", "second didWake"])
    }

    @Test("A child without a handler is skipped; the others still hear the event")
    func silentChild() {
        let source = FakeSystemEvents()
        let sut = makeSUT(source)
        _ = sut.child()
        let listening = sut.child()
        var heard: [SystemEvent] = []
        listening.onEvent = { heard.append($0) }

        source.emit(.sessionResigned)

        #expect(heard == [.sessionResigned])
    }

    @Test("The source keeps the fan-out alive: children hear events when nobody else holds the fan-out")
    func keptAliveBySource() {
        let source = FakeSystemEvents()
        let child = SystemEventsFanout(source: source).child()
        var heard: [SystemEvent] = []
        child.onEvent = { heard.append($0) }

        source.emit(.didWake)

        #expect(heard == [.didWake])
    }

    @Test("Children read the boot session and running apps from the source")
    func passthrough() {
        let source = FakeSystemEvents(bootSessionID: "boot-7", bundleIDs: ["com.example.tool"])
        let sut = makeSUT(source)

        let child = sut.child()

        #expect(child.bootSessionID == "boot-7")
        #expect(child.runningBundleIDs() == ["com.example.tool"])
    }

    @Test("The fan-out itself reads the boot session from the source without making a child")
    func bootSessionWithoutChild() {
        let source = FakeSystemEvents(bootSessionID: "boot-7")
        let sut = makeSUT(source)

        #expect(sut.bootSessionID == "boot-7")
    }
}

// MARK: - Helpers

private extension SystemEventsFanoutTests {

    func makeSUT(_ source: FakeSystemEvents) -> SystemEventsFanout {
        SystemEventsFanout(source: source)
    }
}
