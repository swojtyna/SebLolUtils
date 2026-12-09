import SebLolUtilsCore
import Testing

@Suite("Termination leases")
struct TerminationLeasesTests {

    @Test("One lease blocking blocks the process; the guard hears only changes")
    func oneLease() {
        let real = SpyTerminationGuard()
        let sut = makeSUT(real)
        let lease = sut.lease()

        lease.setSuddenTerminationAllowed(false)
        lease.setSuddenTerminationAllowed(false)
        lease.setSuddenTerminationAllowed(true)

        #expect(real.calls == [false, true])
    }

    @Test("Sudden termination comes back only when every lease allows it")
    func everyLeaseMustAllow() {
        let real = SpyTerminationGuard()
        let sut = makeSUT(real)
        let first = sut.lease()
        let second = sut.lease()

        first.setSuddenTerminationAllowed(false)
        second.setSuddenTerminationAllowed(false)
        first.setSuddenTerminationAllowed(true)
        let afterFirst = real.calls
        second.setSuddenTerminationAllowed(true)

        #expect(afterFirst == [false])
        #expect(real.calls == [false, true])
    }

    @Test("A new lease starts allowed and changes nothing")
    func newLeaseAllows() {
        let real = SpyTerminationGuard()
        let sut = makeSUT(real)

        _ = sut.lease()
        _ = sut.lease()

        #expect(real.calls.isEmpty)
    }
}

// MARK: - Helpers

private extension TerminationLeasesTests {

    func makeSUT(_ real: SpyTerminationGuard) -> TerminationLeases {
        TerminationLeases(guard: real)
    }
}
