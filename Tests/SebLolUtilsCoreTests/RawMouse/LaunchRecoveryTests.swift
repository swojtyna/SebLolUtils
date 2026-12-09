import SebLolUtilsCore
import Testing

@Suite("Launch recovery")
struct LaunchRecoveryTests {

    private let entry = RawMouseFakes.entry(RawMouseFakes.m1, original: 1_000)

    @Test("No record: nothing, no store calls")
    func noRecord() {
        let store = InMemoryRecoveryStore()

        #expect(makeSUT(store).load() == .nothing)
        #expect(store.operations.isEmpty)
    }

    @Test("Record from this boot: its entries are held")
    func sameBoot() {
        let store = InMemoryRecoveryStore(stored: RawMouseFakes.record([entry]))

        #expect(makeSUT(store).load() == .held([entry]))
        #expect(store.operations.isEmpty)
    }

    @Test("Record from another boot: cleared, nothing held")
    func otherBoot() {
        let store = InMemoryRecoveryStore(stored: RawMouseFakes.record([entry], boot: "boot-0"))

        #expect(makeSUT(store).load() == .nothing)
        #expect(store.operations == [.clear])
    }

    @Test("Corrupt record: moved aside")
    func corrupt() {
        let store = InMemoryRecoveryStore(stored: .corrupt)

        #expect(makeSUT(store).load() == .corruptMovedAside)
        #expect(store.operations == [.moveCorruptAside])
    }
}

// MARK: - Private

private extension LaunchRecoveryTests {

    func makeSUT(_ store: InMemoryRecoveryStore) -> LaunchRecovery {
        LaunchRecovery(store: store, bootSessionID: "boot-1", logger: SpyLogSink())
    }
}
