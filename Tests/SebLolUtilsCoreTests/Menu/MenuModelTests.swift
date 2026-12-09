import SebLolUtilsCore
import Testing

@Suite("Menu model")
struct MenuModelTests {

    nonisolated static let iconRows: [(RawMouseStatus, IconState)] = [
        (.off, .idle),
        (.waitingForGame, .idle),
        (.active(deviceCount: 0), .idle),
        (.active(deviceCount: 2), .holding),
        (.writeFailed, .error),
        (.conflict(deviceName: "M", suspectedApps: []), .error),
        (.restorePending, .error),
    ]

    @Test("A. No game, feature off: status, the Mouse section with the toggle, footer, nothing else")
    func stateA() {
        let sut = MenuModel(state: rawMouseState())

        #expect(sut.items == [
            MenuItemModel(.statusLine(title: "No game running", showsGameIcon: false)),
            MenuItemModel(.separator),
            MenuItemModel(.sectionHeader(title: "Mouse")),
            rawMouseToggle(subtitle: "No acceleration in a match · restored after", isOn: false),
            MenuItemModel(.separator),
        ] + footer(loginOn: false))
        #expect(sut.icon == .idle)
    }

    @Test("D. In match and holding: game icon, checked toggle, Option-only Restore Now")
    func stateD() {
        let state = rawMouseState(
            league: LeagueState(match: .frontmost, isClientOpen: true),
            isRawMouseEnabled: true,
            rawMouseStatus: .active(deviceCount: 1),
            loginItemStatus: .enabled,
        )

        let sut = MenuModel(state: state)

        #expect(sut.items == [
            MenuItemModel(.statusLine(title: "In match", showsGameIcon: true)),
            MenuItemModel(.separator),
            MenuItemModel(.sectionHeader(title: "Mouse")),
            rawMouseToggle(subtitle: "Acceleration off · back when the match ends", isOn: true),
            restoreNowAlternate,
            MenuItemModel(.separator),
        ] + footer(loginOn: true))
        #expect(sut.icon == .holding)
    }

    @Test("C. Lobby shows the client status line with the game icon")
    func stateC() {
        let state = rawMouseState(league: LeagueState(match: .notRunning, isClientOpen: true), isRawMouseEnabled: true)

        let sut = MenuModel(state: state)

        #expect(sut.items.first == MenuItemModel(.statusLine(title: "League client open", showsGameIcon: true)))
    }

    @Test("Icon is filled only while holding and badged on errors", arguments: iconRows)
    func iconTable(status: RawMouseStatus, expected: IconState) {
        let sut = MenuModel(state: rawMouseState(isRawMouseEnabled: true, rawMouseStatus: status))

        #expect(sut.icon == expected)
    }

    @Test("F. Write failed: Try Again row with Option-only diagnostics, toggle stays checked (feature on)")
    func writeFailed() {
        let sut = MenuModel(state: rawMouseState(isRawMouseEnabled: true, rawMouseStatus: .writeFailed))

        #expect(Array(sut.items[2 ... 4]) == [
            MenuItemModel(.warning(
                title: "⚠︎ Raw Mouse in Game failed · Try Again",
                action: .feature(.rawMouse, .retry),
            )),
            MenuItemModel(
                .standard(title: "Copy Diagnostic Info", action: .copyDiagnostics, keyEquivalent: nil),
                isAlternate: true,
            ),
            MenuItemModel(.separator),
        ])
        #expect(sut.items[5] == MenuItemModel(.sectionHeader(title: "Mouse")))
        #expect(sut.items[6] == rawMouseToggle(subtitle: "Failed · your settings are unchanged", isOn: true))
    }

    @Test("Restore pending: Restore Now warning above a still-checked toggle")
    func restorePending() {
        let sut = MenuModel(state: rawMouseState(isRawMouseEnabled: true, rawMouseStatus: .restorePending))

        #expect(sut.items[2] == MenuItemModel(.warning(
            title: "⚠︎ Mouse acceleration not restored · Restore Now",
            action: .feature(.rawMouse, .restoreNow),
        )))
        #expect(sut.items[5] == rawMouseToggle(subtitle: "Restore pending", isOn: true))
    }

    @Test("Conflict warning names the suspected app and the device")
    func conflict() {
        let status = RawMouseStatus.conflict(deviceName: "Basilisk", suspectedApps: ["LinearMouse"])

        let sut = MenuModel(state: rawMouseState(isRawMouseEnabled: true, rawMouseStatus: status))

        #expect(sut.items[2] == MenuItemModel(.warning(
            title: "⚠︎ LinearMouse keeps changing Basilisk · Try Again",
            action: .feature(.rawMouse, .retry),
        )))
    }

    @Test("Recovery notice is a gray line right under the status line")
    func recoveryNotice() {
        let sut = MenuModel(state: rawMouseState(recoveryNotice: .restoredAfterCrash))

        #expect(sut.items[1] == MenuItemModel(.info(
            title: "✓ Restored mouse acceleration after a crash",
        )))
    }

    @Test("Corrupt record notice tells the user how macOS gives the value back")
    func corruptRecordNotice() {
        let sut = MenuModel(state: rawMouseState(recoveryNotice: .corruptRecordMovedAside))

        #expect(sut.items[1] == MenuItemModel(.info(
            title: "Saved mouse settings unreadable · replug the mouse",
        )))
    }

    @Test("Login item awaiting approval: warning opens Login Items, toggle unchecked with subtitle")
    func loginItemApproval() {
        let sut = MenuModel(state: rawMouseState(loginItemStatus: .requiresApproval))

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

    @Test("A failed Launch at Login change shows a warning, the short reason under the toggle and badges the icon")
    func loginItemFailed() {
        let sut = MenuModel(state: rawMouseState(loginItemError: "Operation not permitted"))

        #expect(sut.items[2] == MenuItemModel(.warning(
            title: "⚠︎ Couldn't change Launch at Login · Open Login Items…",
            action: .openLoginItemsSettings,
        )))
        #expect(sut.items.contains(launchAtLoginToggle(subtitle: "Operation not permitted")))
        #expect(sut.icon == .error)
    }

    @Test(
        "A never-registered copy (notFound) is off and clickable like notRegistered, with no warning",
        arguments: [LoginItemStatus.notFound, .notRegistered],
    )
    func loginItemNotRegistered(status: LoginItemStatus) {
        let sut = MenuModel(state: rawMouseState(loginItemStatus: status))

        #expect(sut.items.contains(launchAtLoginToggle(subtitle: nil)))
        #expect(!sut.items.contains(MenuItemModel(.warning(
            title: "⚠︎ Couldn't change Launch at Login · Open Login Items…",
            action: .openLoginItemsSettings,
        ))))
        #expect(sut.icon == .idle)
    }
}

// MARK: - Helpers

private extension MenuModelTests {

    var restoreNowAlternate: MenuItemModel {
        let action = MenuAction.feature(.rawMouse, .restoreNow)
        return MenuItemModel(
            .standard(title: "Restore Mouse Acceleration Now", action: action, keyEquivalent: nil),
            isAlternate: true,
        )
    }

    /// The menu state with Raw Mouse as the only registered feature, as `FeatureHost` reports it.
    func rawMouseState(
        league: LeagueState = LeagueState(match: .notRunning, isClientOpen: false),
        isRawMouseEnabled: Bool = false,
        rawMouseStatus: RawMouseStatus = .off,
        loginItemStatus: LoginItemStatus = .notRegistered,
        loginItemError: String? = nil,
        recoveryNotice: RecoveryNotice? = nil,
    ) -> AppState {
        let presentation = RawMouseMenuText.presentation(
            isEnabled: isRawMouseEnabled,
            status: rawMouseStatus,
            notice: recoveryNotice,
            league: league,
        )
        return AppState(
            league: league,
            features: [
                FeatureRowState(
                    descriptor: RawMouseMenuText.descriptor,
                    isEnabled: isRawMouseEnabled,
                    presentation: presentation,
                ),
            ],
            loginItemStatus: loginItemStatus,
            loginItemError: loginItemError,
        )
    }

    func launchAtLoginToggle(subtitle: String?) -> MenuItemModel {
        MenuItemModel(.toggle(
            title: "Launch at Login",
            subtitle: subtitle,
            isOn: false,
            isEnabled: true,
            action: .toggleLaunchAtLogin,
        ))
    }

    func rawMouseToggle(subtitle: String, isOn: Bool) -> MenuItemModel {
        MenuItemModel(.toggle(
            title: "Raw Mouse in Game",
            subtitle: subtitle,
            isOn: isOn,
            isEnabled: true,
            action: .toggle(.rawMouse),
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
}
