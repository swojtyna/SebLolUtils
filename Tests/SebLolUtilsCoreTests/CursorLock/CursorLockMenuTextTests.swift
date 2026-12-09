import SebLolUtilsCore
import Testing

@Suite("Cursor Lock: menu text")
struct CursorLockMenuTextTests {

    private let display = CursorLockFixture.displayA
    private let match = CursorLockFixture.match

    @Test("The area row names the source, size and display")
    func areaTitles() {
        let window = DetectedWindow(frame: display.bounds, mode: .displaySized)
        let detected = LockAreaResolver.resolve(.gameWindow, window: window, displays: [display])
        let preset = LockAreaSetting(kind: .size(width: 1600, height: 900, anchor: .centered))
        let custom = LockAreaSetting(kind: .size(width: 1500, height: 900, anchor: .centered), displayID: "A")

        let detectedTitle = CursorLockMenuText.areaTitle(setting: .gameWindow, area: detected)

        #expect(detectedTitle == "Lock Area: Game window 1920×1080 on DELL A")
        #expect(CursorLockMenuText.areaTitle(setting: .gameWindow, area: nil) == "Lock Area: Game window")
        #expect(CursorLockMenuText.areaDescription(
            setting: preset,
            area: LockAreaResolver.resolve(preset, window: window, displays: [display]),
        ) == "1600×900, centered on DELL A")
        #expect(CursorLockMenuText.areaDescription(
            setting: custom,
            area: LockAreaResolver.resolve(custom, window: nil, displays: [display]),
        ) == "Custom 1500×900 on DELL A")
    }

    @Test("The submenu checks the current preset and hides sizes larger than the game's display")
    func submenu() throws {
        let presentation = CursorLockMenuText.presentation(
            context: match,
            status: .noWindow,
            setting: LockAreaSetting(kind: .size(width: 1600, height: 900, anchor: .centered)),
            gameDisplay: display,
            notice: nil,
        )

        let items = try #require(submenuItems(presentation.options.last))

        #expect(titles(items, checkedOnly: true) == ["1600 × 900"])
        #expect(!titles(items, checkedOnly: false).contains("2560 × 1440"))
        #expect(presentation.subtitle == "Looking for the game window")
    }

    @Test("The submenu ends with the edge inset option, unchecked by default")
    func edgeInsetRow() throws {
        let make = { (isOn: Bool) in
            CursorLockMenuText.presentation(
                context: match,
                status: .noWindow,
                setting: .gameWindow,
                gameDisplay: display,
                notice: nil,
                isEdgeInsetOn: isOn,
            )
        }

        let off = try #require(submenuItems(make(false).options.last)?.last)
        let on = try #require(submenuItems(make(true).options.last)?.last)

        guard case let .toggle(title, _, isOn, _, action) = off.kind else {
            Issue.record("not a toggle")
            return
        }
        #expect(title == "Keep 2 pt Off Top & Shared Edges")
        #expect(!isOn)
        #expect(action == .feature(.cursorLock, .toggleOption(CursorLockMenuText.edgeInsetOptionID)))
        #expect(titles([on], checkedOnly: true) == [title])
    }

    @Test("Off: no rows under the toggle and the icon stays idle")
    func off() {
        let presentation = CursorLockMenuText.presentation(
            context: FeatureContext(),
            status: .off,
            setting: .gameWindow,
            gameDisplay: nil,
            notice: nil,
        )

        #expect(presentation == FeaturePresentation())
    }

    @Test("On and waiting: lobby and background say so like the other features; no game says nothing")
    func waitingSubtitles() {
        let subtitle = { (league: LeagueState) in
            CursorLockMenuText.presentation(
                context: FeatureContext(league: league, isEnabled: true),
                status: .waitingForGame,
                setting: .gameWindow,
                gameDisplay: nil,
                notice: nil,
            ).subtitle
        }
        let lobby = subtitle(LeagueState(match: .notRunning, isClientOpen: true))
        let background = subtitle(LeagueState(match: .background, isClientOpen: true))

        #expect(lobby == "Applies when the match starts")
        #expect(background == "Paused while the game is in the background")
        #expect(subtitle(LeagueState(match: .notRunning, isClientOpen: false)) == nil)
    }

    @Test("Diagnostics carry status and sizes, never display names")
    func diagnostics() {
        let lines = CursorLockDiagnostics(
            isEnabled: true,
            status: .noWindow,
            setting: LockAreaSetting(kind: .size(width: 1500, height: 900, anchor: .centered), displayID: "A"),
            window: nil,
            displayCount: 2,
            isTapRunning: true,
        ).lines

        #expect(lines == [
            "Cursor Lock: on, no game window, tap running",
            "Cursor Lock area: custom on a chosen display, game window none, displays 2",
        ])
        #expect(!lines.joined().contains("DELL"))
    }
}

// MARK: - Helpers

private extension CursorLockMenuTextTests {

    func submenuItems(_ item: MenuItemModel?) -> [MenuItemModel]? {
        guard case let .submenu(_, items) = item?.kind else {
            return nil
        }
        return items
    }

    func titles(_ items: [MenuItemModel], checkedOnly: Bool) -> [String] {
        items.compactMap { item -> String? in
            guard case let .toggle(title, _, isOn, _, _) = item.kind, isOn || !checkedOnly else {
                return nil
            }
            return title
        }
    }
}
