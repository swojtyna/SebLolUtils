/// The whole menu as data, a pure function of `AppState` (menu-ux.md §3, §4). The view layer only renders it.
/// Order: status line, one-time notice, warnings (worded as the fix), Raw Mouse toggle, footer.
public struct MenuModel: Equatable, Sendable {

    public let items: [MenuItemModel]
    public let icon: IconState

    public init(state: AppState) {
        items = Self.makeItems(for: state)
        icon = Self.makeIcon(for: state)
    }
}

// MARK: - Private

private extension MenuModel {

    enum Text {

        static let noGame = "No game running"
        static let lobby = "League client open"
        static let inMatch = "In match"
        static let restoredAfterCrash = "✓ Restored pointer settings after SebLolUtils quit unexpectedly"
        static let corruptRecord = "Saved pointer settings were unreadable · check System Settings → Mouse"
        static let writeFailed = "⚠︎ Raw Mouse couldn't turn off acceleration · Try Again"
        static let restorePending = "⚠︎ Pointer settings not restored · Restore Now"
        static let loginApproval = "⚠︎ Allow SebLolUtils in Login Items…"
        static let loginFailed = "⚠︎ Couldn't change Launch at Login · Open Login Items…"
        static let rawMouse = "Raw Mouse in Game"
        static let restoreNow = "Restore Pointer Settings Now"
        static let launchAtLogin = "Launch at Login"
        static let about = "About SebLolUtils"
        static let copyDiagnostics = "Copy Diagnostic Info"
        static let quit = "Quit SebLolUtils"
    }

    static var separator: MenuItemModel {
        MenuItemModel(.separator)
    }

    static func makeItems(for state: AppState) -> [MenuItemModel] {
        var items = [statusLine(state)] + noticeLine(state) + [separator]
        let warnings = warningRows(state)
        if !warnings.isEmpty {
            items += warnings + [separator]
        }
        return items + rawMouseRows(state) + [separator] + footerRows(state)
    }

    static func makeIcon(for state: AppState) -> IconState {
        switch state.rawMouseStatus {
        case .writeFailed, .conflict, .restorePending:
            return .error
        case .active(let count) where count > 0 && !state.loginItemFailed:
            return .holding
        case .off, .waitingForGame, .active:
            return state.loginItemFailed ? .error : .idle
        }
    }

    // MARK: Rows

    static func statusLine(_ state: AppState) -> MenuItemModel {
        if state.league.match != .notRunning {
            return MenuItemModel(.statusLine(title: Text.inMatch, showsGameIcon: true))
        }
        if state.league.isClientOpen {
            return MenuItemModel(.statusLine(title: Text.lobby, showsGameIcon: true))
        }
        return MenuItemModel(.statusLine(title: Text.noGame, showsGameIcon: false))
    }

    static func noticeLine(_ state: AppState) -> [MenuItemModel] {
        switch state.recoveryNotice {
        case .restoredAfterCrash:
            [MenuItemModel(.info(title: Text.restoredAfterCrash))]
        case .corruptRecordMovedAside:
            [MenuItemModel(.info(title: Text.corruptRecord))]
        case nil:
            []
        }
    }

    static func warningRows(_ state: AppState) -> [MenuItemModel] {
        rawMouseWarnings(state.rawMouseStatus) + loginItemWarnings(state)
    }

    static func rawMouseWarnings(_ status: RawMouseStatus) -> [MenuItemModel] {
        let diagnostics = MenuItemModel(
            .standard(title: Text.copyDiagnostics, action: .copyDiagnostics, keyEquivalent: nil),
            isAlternate: true,
        )
        switch status {
        case .writeFailed:
            return [MenuItemModel(.warning(title: Text.writeFailed, action: .retry)), diagnostics]
        case let .conflict(deviceName, suspectedApps):
            let writer = suspectedApps.isEmpty ? "Another app" : suspectedApps.joined(separator: ", ")
            let title = "⚠︎ \(writer) keeps changing \(deviceName) · Try Again"
            return [MenuItemModel(.warning(title: title, action: .retry)), diagnostics]
        case .restorePending:
            return [MenuItemModel(.warning(title: Text.restorePending, action: .restoreNow))]
        case .off, .waitingForGame, .active:
            return []
        }
    }

    static func loginItemWarnings(_ state: AppState) -> [MenuItemModel] {
        if state.loginItemStatus == .requiresApproval {
            return [MenuItemModel(.warning(title: Text.loginApproval, action: .openLoginItemsSettings))]
        }
        if state.loginItemFailed {
            return [MenuItemModel(.warning(title: Text.loginFailed, action: .openLoginItemsSettings))]
        }
        return []
    }

    static func rawMouseRows(_ state: AppState) -> [MenuItemModel] {
        let isOn = state.isRawMouseEnabled && state.rawMouseStatus != .writeFailed
        let toggle = MenuItemModel(.toggle(
            title: Text.rawMouse,
            subtitle: rawMouseSubtitle(state),
            isOn: isOn,
            isEnabled: true,
            action: .toggleRawMouse,
        ))
        guard case .active(let count) = state.rawMouseStatus, count > 0 else {
            return [toggle]
        }
        let restore = MenuItemModel(
            .standard(title: Text.restoreNow, action: .restoreNow, keyEquivalent: nil),
            isAlternate: true,
        )
        return [toggle, restore]
    }

    static func footerRows(_ state: AppState) -> [MenuItemModel] {
        [
            MenuItemModel(.toggle(
                title: Text.launchAtLogin,
                subtitle: loginItemSubtitle(state.loginItemStatus),
                isOn: state.loginItemStatus == .enabled,
                isEnabled: state.loginItemStatus != .notFound,
                action: .toggleLaunchAtLogin,
            )),
            MenuItemModel(.standard(title: Text.about, action: .about, keyEquivalent: nil)),
            MenuItemModel(
                .standard(title: Text.copyDiagnostics, action: .copyDiagnostics, keyEquivalent: nil),
                isAlternate: true,
            ),
            MenuItemModel(.standard(title: Text.quit, action: .quit, keyEquivalent: "q")),
        ]
    }

    // MARK: Subtitles

    static func rawMouseSubtitle(_ state: AppState) -> String {
        guard state.isRawMouseEnabled else {
            return state.league.match == .notRunning
                ? "Turns off acceleration during a match, restores it after"
                : "Off · your settings are untouched"
        }
        switch state.rawMouseStatus {
        case .active(let count):
            return count > 0 ? "Acceleration off · restores when the match ends" : "No mouse with acceleration found"
        case .writeFailed:
            return "Failed – your settings are unchanged"
        case .conflict:
            return "Paused – another app is changing the mouse"
        case .restorePending:
            return "Restore pending"
        case .off, .waitingForGame:
            return waitingSubtitle(state.league)
        }
    }

    static func waitingSubtitle(_ league: LeagueState) -> String {
        switch league.match {
        case .frontmost:
            "Paused until the match ends"
        case .background:
            "Paused while the game is in the background"
        case .notRunning:
            league.isClientOpen ? "Applies when the match starts" : "Waiting for a match"
        }
    }

    static func loginItemSubtitle(_ status: LoginItemStatus) -> String? {
        switch status {
        case .requiresApproval:
            "Needs approval in System Settings"
        case .notFound:
            "Unavailable for this copy of the app"
        case .notRegistered, .enabled:
            nil
        }
    }
}
