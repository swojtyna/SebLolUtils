import SebLolUtilsCore
import Testing

@Suite("Cursor Restore: menu text")
struct CursorRestoreMenuTextTests {

    private let inMatch = LeagueState(match: .frontmost, isClientOpen: true)
    private let noGame = LeagueState(match: .notRunning, isClientOpen: false)

    @Test("Off: one short line; the risk lives in the enable alert, not in menu rows")
    func offIsShort() {
        let sut = CursorRestoreMenuText.presentation(isEnabled: false, status: .idle, league: noGame)

        #expect(sut.subtitle == "Experimental · presses A when the cursor resets")
        #expect(sut.options.isEmpty)
        #expect(sut.activity == .idle)
    }

    @Test("Enable alert: Turn On / Cancel, names the synthetic key, anti-cheat, key position and rebinds")
    func enableAlert() throws {
        let alert = try #require(CursorRestoreMenuText.descriptor.enableConfirmation)

        #expect(alert.confirmTitle == "Turn On")
        #expect(alert.cancelTitle == "Cancel")
        for phrase in ["fake \"A\" key press", "anti-cheat", "AZERTY", "attack-move", "rebound", "chat"] {
            #expect(alert.message.contains(phrase), "missing: \(phrase)")
        }
    }

    @Test("Watching: says so, no risk rows, icon untouched")
    func watching() {
        let sut = CursorRestoreMenuText.presentation(isEnabled: true, status: .watching, league: inMatch)

        #expect(sut.subtitle == "Watching the cursor · presses A when it turns into the arrow")
        #expect(sut.options.isEmpty)
        #expect(sut.activity == .idle)
    }

    @Test("Stopped: a Try Again warning aimed at this feature")
    func stopped() {
        let sut = CursorRestoreMenuText.presentation(isEnabled: true, status: .stopped, league: inMatch)

        let retry = MenuItemModel(.warning(
            title: "⚠︎ Cursor Restore stopped after 3 tries · Try Again",
            action: .feature(.cursorRestore, .retry),
        ))
        #expect(sut.warnings == [retry])
        #expect(sut.activity == .attention)
    }

    @Test("On, waiting for the match: lobby and background wording")
    func waiting() {
        let lobby = LeagueState(match: .notRunning, isClientOpen: true)
        let background = LeagueState(match: .background, isClientOpen: true)

        #expect(CursorRestoreMenuText.presentation(isEnabled: true, status: .idle, league: lobby).subtitle
            == "Works when the match starts")
        #expect(CursorRestoreMenuText.presentation(isEnabled: true, status: .idle, league: background).subtitle
            == "Paused while the game is in the background")
    }

    @Test("Descriptor: own id and title, needs Accessibility")
    func descriptor() {
        let sut = CursorRestoreMenuText.descriptor

        #expect(sut.id == .cursorRestore)
        #expect(sut.title == "Restore League Cursor")
        #expect(sut.permissions == [.accessibility])
    }
}
