import SebLolUtilsCore
import Testing

@Suite("Menu model")
struct MenuModelTests {

    nonisolated struct SubtitleRow: Sendable, CustomTestStringConvertible {

        let name: String
        let enabled: Bool
        let status: RawMouseStatus
        let match: GameState
        let lobby: Bool
        let expected: String

        var testDescription: String { name }

        init(
            _ name: String,
            _ enabled: Bool,
            _ status: RawMouseStatus,
            _ match: GameState,
            _ lobby: Bool,
            _ expected: String,
        ) {
            self.name = name
            self.enabled = enabled
            self.status = status
            self.match = match
            self.lobby = lobby
            self.expected = expected
        }
    }

    nonisolated static let explainer = "Turns off acceleration during a match, restores it after"
    nonisolated static let holding = "Acceleration off · restores when the match ends"
    nonisolated static let background = "Paused while the game is in the background"
    nonisolated static let conflictStatus = RawMouseStatus.conflict(deviceName: "M", suspectedApps: [])

    nonisolated static let subtitleRows: [SubtitleRow] = [
        SubtitleRow("A off, no game", false, .off, .notRunning, false, explainer),
        SubtitleRow("B armed, no game", true, .waitingForGame, .notRunning, false, "Waiting for a match"),
        SubtitleRow("C armed, lobby", true, .waitingForGame, .notRunning, true, "Applies when the match starts"),
        SubtitleRow("D active", true, .active(deviceCount: 1), .frontmost, true, holding),
        SubtitleRow("D off in match", false, .off, .frontmost, true, "Off · your settings are untouched"),
        SubtitleRow("no mouse", true, .active(deviceCount: 0), .frontmost, false, "No mouse with acceleration found"),
        SubtitleRow("background", true, .waitingForGame, .background, true, background),
        SubtitleRow("frontmost, released", true, .waitingForGame, .frontmost, false, "Paused until the match ends"),
        SubtitleRow("F write failed", true, .writeFailed, .frontmost, false, "Failed – your settings are unchanged"),
        SubtitleRow("conflict", true, conflictStatus, .frontmost, false, "Paused – another app is changing the mouse"),
        SubtitleRow("restore pending", true, .restorePending, .notRunning, false, "Restore pending"),
    ]

    nonisolated static let iconRows: [(RawMouseStatus, IconState)] = [
        (.off, .idle),
        (.waitingForGame, .idle),
        (.active(deviceCount: 0), .idle),
        (.active(deviceCount: 2), .holding),
        (.writeFailed, .error),
        (.conflict(deviceName: "M", suspectedApps: []), .error),
        (.restorePending, .error),
    ]

    @Test("A. No game, feature off: status, toggle, footer, nothing else")
    func stateA() {
        let sut = MenuModel(state: AppState())

        #expect(sut.items == [
            MenuItemModel(.statusLine(title: "No game running", showsGameIcon: false)),
            MenuItemModel(.separator),
            rawMouseToggle(subtitle: "Turns off acceleration during a match, restores it after", isOn: false),
            MenuItemModel(.separator),
        ] + footer(loginOn: false))
        #expect(sut.icon == .idle)
    }

    @Test("D. In match and holding: game icon, checked toggle, Option-only Restore Now")
    func stateD() {
        let state = AppState(
            league: LeagueState(match: .frontmost, isClientOpen: true),
            isRawMouseEnabled: true,
            rawMouseStatus: .active(deviceCount: 1),
            loginItemStatus: .enabled,
        )

        let sut = MenuModel(state: state)

        #expect(sut.items == [
            MenuItemModel(.statusLine(title: "In match", showsGameIcon: true)),
            MenuItemModel(.separator),
            rawMouseToggle(subtitle: "Acceleration off · restores when the match ends", isOn: true),
            MenuItemModel(
                .standard(title: "Restore Pointer Settings Now", action: .restoreNow, keyEquivalent: nil),
                isAlternate: true,
            ),
            MenuItemModel(.separator),
        ] + footer(loginOn: true))
        #expect(sut.icon == .holding)
    }

    @Test("C. Lobby shows the client status line with the game icon")
    func stateC() {
        let state = AppState(league: LeagueState(match: .notRunning, isClientOpen: true), isRawMouseEnabled: true)

        let sut = MenuModel(state: state)

        #expect(sut.items.first == MenuItemModel(.statusLine(title: "League client open", showsGameIcon: true)))
    }

    @Test("Raw Mouse subtitle follows the live state", arguments: subtitleRows)
    func subtitleTable(row: SubtitleRow) {
        let state = AppState(
            league: LeagueState(match: row.match, isClientOpen: row.lobby),
            isRawMouseEnabled: row.enabled,
            rawMouseStatus: row.status,
        )

        let sut = MenuModel(state: state)

        #expect(rawMouseSubtitle(in: sut) == row.expected)
    }

    @Test("Icon is filled only while holding and badged on errors", arguments: iconRows)
    func iconTable(status: RawMouseStatus, expected: IconState) {
        let sut = MenuModel(state: AppState(isRawMouseEnabled: true, rawMouseStatus: status))

        #expect(sut.icon == expected)
    }

    @Test("F. Write failed: Try Again row with Option-only diagnostics, toggle stays checked (feature on)")
    func writeFailed() {
        let sut = MenuModel(state: AppState(isRawMouseEnabled: true, rawMouseStatus: .writeFailed))

        #expect(Array(sut.items[2 ... 4]) == [
            MenuItemModel(.warning(title: "⚠︎ Raw Mouse couldn't turn off acceleration · Try Again", action: .retry)),
            MenuItemModel(
                .standard(title: "Copy Diagnostic Info", action: .copyDiagnostics, keyEquivalent: nil),
                isAlternate: true,
            ),
            MenuItemModel(.separator),
        ])
        #expect(sut.items[5] == rawMouseToggle(subtitle: "Failed – your settings are unchanged", isOn: true))
    }

    @Test("Restore pending: Restore Now warning above a still-checked toggle")
    func restorePending() {
        let sut = MenuModel(state: AppState(isRawMouseEnabled: true, rawMouseStatus: .restorePending))

        #expect(sut.items[2] == MenuItemModel(.warning(
            title: "⚠︎ Pointer settings not restored · Restore Now",
            action: .restoreNow,
        )))
        #expect(sut.items[4] == rawMouseToggle(subtitle: "Restore pending", isOn: true))
    }

    @Test("Conflict warning names the suspected app and the device")
    func conflict() {
        let status = RawMouseStatus.conflict(deviceName: "Basilisk", suspectedApps: ["LinearMouse"])

        let sut = MenuModel(state: AppState(isRawMouseEnabled: true, rawMouseStatus: status))

        #expect(sut.items[2] == MenuItemModel(.warning(
            title: "⚠︎ LinearMouse keeps changing Basilisk · Try Again",
            action: .retry,
        )))
    }

    @Test("Recovery notice is a gray line right under the status line")
    func recoveryNotice() {
        let sut = MenuModel(state: AppState(recoveryNotice: .restoredAfterCrash))

        #expect(sut.items[1] == MenuItemModel(.info(
            title: "✓ Restored pointer settings after SebLolUtils quit unexpectedly",
        )))
    }

    @Test("Corrupt record notice tells the user how macOS gives the value back")
    func corruptRecordNotice() {
        let sut = MenuModel(state: AppState(recoveryNotice: .corruptRecordMovedAside))

        #expect(sut.items[1] == MenuItemModel(.info(
            title: "Saved pointer settings were unreadable · replug the mouse or move the Tracking speed slider",
        )))
    }

    @Test("Login item awaiting approval: warning opens Login Items, toggle unchecked with subtitle")
    func loginItemApproval() {
        let sut = MenuModel(state: AppState(loginItemStatus: .requiresApproval))

        #expect(sut.items[2] == MenuItemModel(.warning(
            title: "⚠︎ Allow SebLolUtils in Login Items…",
            action: .openLoginItemsSettings,
        )))
        #expect(sut.items.contains(MenuItemModel(.toggle(
            title: "Launch at Login",
            subtitle: "Needs approval in System Settings",
            isOn: false,
            isEnabled: true,
            action: .toggleLaunchAtLogin,
        ))))
    }

    @Test("A failed Launch at Login change shows a warning and badges the icon")
    func loginItemFailed() {
        let sut = MenuModel(state: AppState(loginItemFailed: true))

        #expect(sut.items[2] == MenuItemModel(.warning(
            title: "⚠︎ Couldn't change Launch at Login · Open Login Items…",
            action: .openLoginItemsSettings,
        )))
        #expect(sut.icon == .error)
    }
}

// MARK: - Helpers

private extension MenuModelTests {

    func rawMouseToggle(subtitle: String, isOn: Bool) -> MenuItemModel {
        MenuItemModel(.toggle(
            title: "Raw Mouse in Game",
            subtitle: subtitle,
            isOn: isOn,
            isEnabled: true,
            action: .toggleRawMouse,
        ))
    }

    func footer(loginOn: Bool) -> [MenuItemModel] {
        [
            MenuItemModel(.toggle(
                title: "Launch at Login",
                subtitle: nil,
                isOn: loginOn,
                isEnabled: true,
                action: .toggleLaunchAtLogin,
            )),
            MenuItemModel(.standard(title: "About SebLolUtils", action: .about, keyEquivalent: nil)),
            MenuItemModel(
                .standard(title: "Copy Diagnostic Info", action: .copyDiagnostics, keyEquivalent: nil),
                isAlternate: true,
            ),
            MenuItemModel(.standard(title: "Quit SebLolUtils", action: .quit, keyEquivalent: "q")),
        ]
    }

    func rawMouseSubtitle(in model: MenuModel) -> String? {
        for item in model.items {
            if case let .toggle(title, subtitle, _, _, _) = item.kind, title == "Raw Mouse in Game" {
                return subtitle
            }
        }
        return nil
    }
}
