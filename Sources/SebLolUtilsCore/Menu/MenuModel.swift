/// The whole menu as data, a pure function of `AppState` (menu-ux.md §3, §4). The view layer only renders it.
/// Order: status line, one-time notices, warnings (worded as the fix), one toggle per feature, footer. Generic over
/// `state.features`: no feature names in here.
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

    static func makeItems(for state: AppState) -> [MenuItemModel] {
        let presentations = state.features.map(\.presentation)
        let notices = presentations.compactMap(\.notice).map { MenuItemModel(.info(title: $0)) }
        var items = [statusLine(state)] + notices + [separator]
        let warnings = presentations.flatMap(\.warnings) + loginItemWarnings(state)
        if !warnings.isEmpty {
            items += warnings + [separator]
        }
        return items + state.features.flatMap { featureRows($0, league: state.league) } + [separator]
            + footerRows(state)
    }

    /// Badge if anything needs attention, else filled while any feature changes the system (menu-ux.md §4).
    static func makeIcon(for state: AppState) -> IconState {
        let activities = state.features.map(\.presentation.activity)
        if activities.contains(.attention) || state.loginItemFailed {
            return .error
        }
        return activities.contains(.active) ? .holding : .idle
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

    static func featureRows(_ row: FeatureRowState, league: LeagueState) -> [MenuItemModel] {
        let toggle = MenuItemModel(.toggle(
            title: row.descriptor.title,
            subtitle: featureSubtitle(row, league: league),
            isOn: row.isEnabled,
            isEnabled: true,
            action: .toggle(row.descriptor.id),
        ))
        return [toggle] + [row.presentation.alternate].compactMap { $0 }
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

    /// The feature's own subtitle; without one, the explainer while off with no game.
    static func featureSubtitle(_ row: FeatureRowState, league: LeagueState) -> String? {
        if let subtitle = row.presentation.subtitle {
            return subtitle
        }
        return !row.isEnabled && league.match == .notRunning ? row.descriptor.offSubtitle : nil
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
