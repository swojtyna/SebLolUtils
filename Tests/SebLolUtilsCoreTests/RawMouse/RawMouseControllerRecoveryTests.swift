import Foundation
import SebLolUtilsCore
import Testing

@Suite("Raw mouse: launch recovery")
struct RawMouseControllerRecoveryTests {

    private let m1 = RawMouseFakes.m1
    private let system = RawMouseFakes.systemValue

    @Test("10. Same boot, game gone: restores the recorded original and clears")
    func sameBootGameGone() {
        let fakes = RawMouseFakes(mice: [m1: -1], stored: storedM1())
        let sut = makeSUT(fakes, enabled: true)

        let calls = fakes.calls { sut.launch() }

        #expect(calls == [.write(system, m1.id), .clear])
        #expect(fakes.journal.stored == .none)
        #expect(sut.recoveryNotice == .restoredAfterCrash)
    }

    @Test("Restore after a crash fails: no success notice, pending warning; the notice follows a later restore")
    func crashRestoreFails() {
        let fakes = RawMouseFakes(mice: [m1: -1], stored: storedM1())
        let sut = makeSUT(fakes, enabled: true)
        fakes.devices.failWrites = [m1.id]

        sut.launch()
        let notice = sut.recoveryNotice
        let status = sut.status
        fakes.devices.failWrites = []
        fakes.timer.fire()

        #expect(notice == nil)
        #expect(status == .restorePending)
        #expect(sut.recoveryNotice == .restoredAfterCrash)
        #expect(sut.status == .waitingForGame)
    }

    @Test("11. Record from another boot is cleared without HID writes")
    func reboot() {
        let fakes = RawMouseFakes(stored: storedM1(boot: "boot-0"))
        let sut = makeSUT(fakes, enabled: true)

        let calls = fakes.calls { sut.launch() }

        #expect(calls == [.clear])
        #expect(sut.recoveryNotice == nil)
    }

    @Test("12. Recovery restores even when the feature is off")
    func recoveryIgnoresToggle() {
        let fakes = RawMouseFakes(mice: [m1: -1], stored: storedM1())
        let sut = makeSUT(fakes, enabled: false)

        let writes = fakes.writes { sut.launch() }

        #expect(writes == [.write(system, m1.id)])
        #expect(sut.status == .off)
    }

    @Test("13. Game still frontmost: keeps holding with the recorded original")
    func gameStillFrontmost() {
        let fakes = RawMouseFakes(mice: [m1: -1], game: .frontmost, stored: storedM1())
        let sut = makeSUT(fakes, enabled: true)

        let launchWrites = fakes.writes { sut.launch() }
        let status = sut.status
        let endWrites = fakes.writes { fakes.game.send(.notRunning) }

        #expect(launchWrites.isEmpty)
        #expect(status == .active(deviceCount: 1))
        #expect(endWrites == [.write(system, m1.id)])
        #expect(sut.recoveryNotice == nil)
    }

    @Test("14. Value already reset by replug or HID restart: no writes, record cleared")
    func valueAlreadyReset() {
        let fakes = RawMouseFakes(stored: storedM1())
        let sut = makeSUT(fakes, enabled: true)

        let writes = fakes.writes { sut.launch() }

        #expect(writes.isEmpty)
        #expect(fakes.journal.stored == .none)
    }

    @Test("15. Corrupt record is moved aside, nothing written, normal operation continues")
    func corruptRecord() {
        let fakes = RawMouseFakes(stored: .corrupt)
        let sut = makeSUT(fakes, enabled: true)

        let launchCalls = fakes.calls { sut.launch() }
        let matchWrites = fakes.writes { fakes.game.send(.frontmost) }

        #expect(launchCalls == [.moveCorruptAside])
        #expect(sut.recoveryNotice == .corruptRecordMovedAside)
        #expect(matchWrites == [.write(-1, m1.id)])
    }

    @Test("Inputs set before launch write nothing until recovery has loaded the record")
    func nothingBeforeLaunch() {
        let fakes = RawMouseFakes(mice: [m1: -1], game: .frontmost, stored: storedM1())
        let sut = makeSUT(fakes, enabled: true)

        let calls = fakes.calls { sut.setPolicy(.whileRunning) }

        #expect(calls.isEmpty)
        #expect(sut.status == .off)
    }

    @Test("Clearing the recovery notice removes it")
    func clearNotice() {
        let fakes = RawMouseFakes(mice: [m1: -1], stored: storedM1())
        let sut = makeSUT(fakes, enabled: false)
        sut.launch()

        sut.clearRecoveryNotice()

        #expect(sut.recoveryNotice == nil)
    }
}

// MARK: - Helpers

private extension RawMouseControllerRecoveryTests {

    /// Not launched: each test launches inside its measured block.
    func makeSUT(_ fakes: RawMouseFakes, enabled: Bool) -> RawMouseController {
        let sut = RawMouseController(environment: fakes.environment)
        fakes.routeGameChanges(to: sut)
        sut.setEnabled(enabled)
        return sut
    }

    func storedM1(boot: String = "boot-1") -> JournalLoadResult<RecoveryRecord> {
        RawMouseFakes.record([RawMouseFakes.entry(m1, original: system)], boot: boot)
    }
}
