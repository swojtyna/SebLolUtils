import SebLolUtilsCore
import Testing

@Suite("Cursor Restore: menu text")
struct CursorRestoreMenuTextTests {

    private let inMatch = LeagueState(match: .frontmost, isClientOpen: true)
    private let noGame = LeagueState(match: .notRunning, isClientOpen: false)

    @Test("Off: explains what it does and shows the risk note in plain words")
    func offShowsRiskNote() {
        let sut = CursorRestoreMenuText.presentation(isEnabled: false, status: .idle, league: noGame)

        #expect(sut.subtitle == "Presses A in the game when its cursor turns into the Mac arrow")
        #expect(sut.options == [
            MenuItemModel(.info(title: "Sends a fake key press to the game; Riot's anti-cheat stance is unknown")),
            MenuItemModel(.info(title: "Your next left click becomes attack-move; may type \"a\" in chat")),
        ])
        #expect(sut.activity == .idle)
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
