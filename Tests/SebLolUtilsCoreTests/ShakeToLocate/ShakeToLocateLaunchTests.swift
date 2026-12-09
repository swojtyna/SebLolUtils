import SebLolUtilsCore
import Testing

@Suite("Shake to Locate: launch recovery (persistent scope)")
@MainActor
struct ShakeToLocateLaunchTests {

    private let match = FeatureContext(league: LeagueState(match: .frontmost, isClientOpen: true), isEnabled: true)

    @Test("Crash in the same boot: shake is restored before anything else and a notice is shown")
    func restoresSameBoot() {
        let fakes = ShakeToLocateFakes(stored: .disabled, journal: .record(ShakeToLocateFakes.record(.enabled)))
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.service.calls == [.setDisabled(false)])
        #expect(fakes.journal.stored == .none)
        #expect(sut.presentation(for: FeatureContext()).notice
            == "✓ Restored Shake to Locate after SebLolUtils quit unexpectedly")
    }

    @Test("The preference survives reboot, so a record from another boot is restored too")
    func restoresOtherBoot() {
        let stored = ShakeToLocateFakes.record(.absent, boot: "older-boot")
        let fakes = ShakeToLocateFakes(stored: .disabled, journal: .record(stored))
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.service.calls == [.setDisabled(false), .removePreference])
        #expect(fakes.service.stored == .absent)
    }

    @Test("The user turned shake back on while the app was gone: no calls, record dropped")
    func userChangedWhileGone() {
        let fakes = ShakeToLocateFakes(stored: .enabled, journal: .record(ShakeToLocateFakes.record(.enabled)))
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.service.calls.isEmpty)
        #expect(fakes.journal.stored == .none)
        #expect(sut.presentation(for: FeatureContext()).notice == nil)
    }

    @Test("Relaunch during a match with the toggle on adopts the record without calls")
    func adoptsDuringMatch() {
        let fakes = ShakeToLocateFakes(stored: .disabled, journal: .record(ShakeToLocateFakes.record(.enabled)))
        let sut = makeSUT(fakes)

        sut.launch(match)
        sut.reconcile(match)

        #expect(fakes.service.calls.isEmpty)
        #expect(fakes.termination.calls == [false])
        #expect(sut.presentation(for: match).activity == .active)
    }

    @Test("Corrupt journal: moved aside, no calls, notice")
    func corrupt() {
        let fakes = ShakeToLocateFakes(stored: .disabled, journal: .corrupt)
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.service.calls.isEmpty)
        #expect(fakes.journal.operations == [.moveCorruptAside])
        #expect(sut.presentation(for: FeatureContext()).notice?.hasPrefix("Saved Shake to Locate setting") == true)
    }

    @Test("Clear Notice drops the notice")
    func clearNotice() {
        let fakes = ShakeToLocateFakes(stored: .disabled, journal: .record(ShakeToLocateFakes.record(.enabled)))
        let sut = makeSUT(fakes)
        sut.launch(FeatureContext())

        sut.perform(.clearNotice)

        #expect(sut.presentation(for: FeatureContext()).notice == nil)
    }

    @Test("Symbols missing after a crash: the preference is put back with public CFPreferences, journal cleared")
    func unavailableRestoresPreference() {
        let fakes = ShakeToLocateFakes(
            stored: .disabled,
            isAvailable: false,
            journal: .record(ShakeToLocateFakes.record(.enabled)),
        )
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.service.calls == [.enablePreference])
        #expect(fakes.service.stored == .enabled)
        #expect(fakes.journal.stored == .none)
        #expect(sut.presentation(for: FeatureContext()).notice
            == "✓ Turned Shake to Locate back on · takes effect after you log out")
        #expect(sut.presentation(for: FeatureContext()).subtitle == "Not available on this version of macOS")
    }

    @Test("Symbols missing, the preference was absent: the key is deleted again")
    func unavailableRemovesPreference() {
        let fakes = ShakeToLocateFakes(
            stored: .disabled,
            isAvailable: false,
            journal: .record(ShakeToLocateFakes.record(.absent)),
        )
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.service.calls == [.removePreference])
        #expect(fakes.service.stored == .absent)
        #expect(fakes.journal.stored == .none)
    }

    @Test("Symbols missing, the user turned shake back on meanwhile: nothing written, record dropped, no notice")
    func unavailableUserChanged() {
        let fakes = ShakeToLocateFakes(
            stored: .enabled,
            isAvailable: false,
            journal: .record(ShakeToLocateFakes.record(.enabled)),
        )
        let sut = makeSUT(fakes)

        sut.launch(FeatureContext())

        #expect(fakes.service.calls.isEmpty)
        #expect(fakes.journal.stored == .none)
        #expect(sut.presentation(for: FeatureContext()).notice == nil)
    }

    // MARK: - Helpers

    private func makeSUT(_ fakes: ShakeToLocateFakes) -> ShakeToLocateFeature {
        ShakeToLocateFeature(
            service: fakes.service,
            journal: fakes.journal,
            bootSessionID: ShakeToLocateFakes.boot,
            termination: fakes.termination,
            logger: fakes.logger,
        )
    }
}
