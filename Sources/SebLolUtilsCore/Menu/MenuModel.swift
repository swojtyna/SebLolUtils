/// The whole menu as data, a pure function of `AppState` (menu-ux.md §3, §4). The view layer only renders it.
/// Order: status line, one-time notice, warnings (worded as the fix), Raw Mouse toggle, footer.
public struct MenuModel: Equatable, Sendable {

    public let items: [MenuItemModel]
    public let icon: IconState

    public init(state: AppState) {
        let rawMouse = RawMouseMenuText.presentation(
            isEnabled: state.isRawMouseEnabled,
            status: state.rawMouseStatus,
            notice: state.recoveryNotice,
            league: state.league,
        )
        items = Self.makeItems(for: state, rawMouse: rawMouse)
        icon = Self.makeIcon(for: state, rawMouse: rawMouse)
    }
}

// MARK: - Private

private extension MenuModel {

    enum Text {

        static let noGame = "No game running"
        static let lobby = "League client open"
        static let inMatch = "In match"
        static let loginApproval = "⚠︎ Allow SebLolUtils in Login Items…"
        static let loginFailed = "⚠︎ Couldn't change Launch at Login · Open Login Items…"
        static let launchAtLogin = "Launch at Login"
        static let about = "About SebLolUtils"
        static let copyDiagnostics = "Copy Diagnostic Info"
        static let quit = "Quit SebLolUtils"
    }

    static var separator: MenuItemModel {
        MenuItemModel(.separator)
    }

    static func makeItems(for state: AppState, rawMouse: FeaturePresentation) -> [MenuItemModel] {
        let notices = [rawMouse.notice].compactMap { $0 }.map { MenuItemModel(.info(title: $0)) }
        var items = [statusLine(state)] + notices + [separator]
        let warnings = rawMouse.warnings + loginItemWarnings(state)
        if !warnings.isEmpty {
            items += warnings + [separator]
        }
        return items + rawMouseRows(state, rawMouse) + [separator] + footerRows(state)
    }

    static func makeIcon(for state: AppState, rawMouse: FeaturePresentation) -> IconState {
        if rawMouse.activity == .attention || state.loginItemFailed {
            return .error
        }
        return rawMouse.activity == .active ? .holding : .idle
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

    static func loginItemWarnings(_ state: AppState) -> [MenuItemModel] {
        if state.loginItemStatus == .requiresApproval {
            return [MenuItemModel(.warning(title: Text.loginApproval, action: .openLoginItemsSettings))]
        }
        if state.loginItemFailed {
            return [MenuItemModel(.warning(title: Text.loginFailed, action: .openLoginItemsSettings))]
        }
        return []
    }

    static func rawMouseRows(_ state: AppState, _ rawMouse: FeaturePresentation) -> [MenuItemModel] {
        let toggle = MenuItemModel(.toggle(
            title: RawMouseMenuText.title,
            subtitle: rawMouse.subtitle,
            isOn: state.isRawMouseEnabled,
            isEnabled: true,
            action: .toggleRawMouse,
        ))
        return [toggle] + [rawMouse.alternate].compactMap { $0 }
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
