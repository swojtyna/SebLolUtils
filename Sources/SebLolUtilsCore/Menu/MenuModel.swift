/// The whole menu as data, a pure function of `AppState` (menu-ux.md §3, §4). The view layer only renders it.
/// Order: status line, one-time notices, warnings (worded as the fix: permissions, feature failures, login item), one
/// titled section per `FeatureGroup` that has features (one toggle each, in registration order), footer. Generic over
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
        static let staleEntry = "Still not allowed? Remove SebLolUtils in Settings (–) and add it again"
    }

    static var separator: MenuItemModel {
        MenuItemModel(.separator)
    }

    static func makeItems(for state: AppState) -> [MenuItemModel] {
        let presentations = state.features.map(\.presentation)
        let notices = presentations.compactMap(\.notice).map { MenuItemModel(.info(title: $0)) }
        var items = [statusLine(state)] + notices + [separator]
        let warnings = permissionWarnings(state.features) + presentations.flatMap(\.warnings)
            + loginItemWarnings(state)
        if !warnings.isEmpty {
            items += warnings + [separator]
        }
        return items + featureSection(state) + footerRows(state)
    }

    /// Badge if anything needs attention, else filled while any feature changes the system (menu-ux.md §4).
    static func makeIcon(for state: AppState) -> IconState {
        let activities = state.features.map(\.presentation.activity)
        let waiting = state.features.contains(where: \.isWaitingForPermission)
        if activities.contains(.attention) || waiting || state.loginItemFailed {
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

    /// One row per missing permission, naming every enabled feature that waits for it. A permission granted in
    /// System Settings that needs a relaunch to apply offers the relaunch instead. Still denied a while after the user
    /// went to System Settings: a second row explains the leftover entry of an older build (remove it, add it again).
    static func permissionWarnings(_ rows: [FeatureRowState]) -> [MenuItemModel] {
        Permission.allCases.flatMap { permission -> [MenuItemModel] in
            let waiting = rows.filter { $0.isEnabled && $0.missingPermissions.contains(permission) }
            guard !waiting.isEmpty else {
                return []
            }
            let titles = list(waiting.map(\.descriptor.title))
            if waiting.allSatisfy({ $0.relaunchPermissions.contains(permission) }) {
                let title = "⚠︎ Relaunch to finish \(permission.title) for \(titles)"
                return [MenuItemModel(.warning(title: title, action: .relaunch))]
            }
            let title = "⚠︎ Allow \(permission.title) for \(titles)…"
            let allow = MenuItemModel(.warning(title: title, action: .grantPermission(permission)))
            guard waiting.contains(where: { $0.stalePermissions.contains(permission) }) else {
                return [allow]
            }
            return [allow, MenuItemModel(.warning(title: Text.staleEntry, action: .grantPermission(permission)))]
        }
    }

    /// "A", "A and B", "A, B and C".
    static func list(_ names: [String]) -> String {
        guard let last = names.last, names.count > 1 else {
            return names.first ?? ""
        }
        return names.dropLast().joined(separator: ", ") + " and " + last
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

    /// Only registered features, one section per group in `FeatureGroup.allCases` order; empty groups are left out.
    static func featureSection(_ state: AppState) -> [MenuItemModel] {
        FeatureGroup.allCases.flatMap { group -> [MenuItemModel] in
            let members = state.features.filter { $0.descriptor.group == group }
            guard !members.isEmpty else {
                return []
            }
            let rows = members.flatMap { featureRows($0, league: state.league) }
            return [MenuItemModel(.sectionHeader(title: group.title))] + rows + [separator]
        }
    }

    static func featureRows(_ row: FeatureRowState, league: LeagueState) -> [MenuItemModel] {
        let toggle = MenuItemModel(.toggle(
            title: row.descriptor.title,
            subtitle: featureSubtitle(row, league: league),
            isOn: row.isEnabled,
            isEnabled: true,
            action: .toggle(row.descriptor.id),
        ))
        return [toggle] + [row.presentation.alternate].compactMap { $0 } + row.presentation.options
    }

    static func footerRows(_ state: AppState) -> [MenuItemModel] {
        [
            MenuItemModel(.toggle(
                title: Text.launchAtLogin,
                subtitle: loginItemSubtitle(state),
                isOn: state.loginItemStatus == .enabled,
                isEnabled: true,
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

    /// Waiting for a permission beats the feature's own subtitle; without one, the explainer while off with no game.
    static func featureSubtitle(_ row: FeatureRowState, league: LeagueState) -> String? {
        if row.isWaitingForRelaunch {
            return "Relaunch to finish \(list(row.missingPermissions.map(\.title)))"
        }
        if row.isWaitingForPermission {
            let noun = row.missingPermissions.count > 1 ? "permissions" : "permission"
            return "Waiting for \(list(row.missingPermissions.map(\.title))) \(noun)"
        }
        if let subtitle = row.presentation.subtitle {
            return subtitle
        }
        return !row.isEnabled && league.match == .notRunning ? row.descriptor.offSubtitle : nil
    }

    /// `.notFound` is what a never-registered copy reports (first install, reinstall with a new ad-hoc signature):
    /// it is off like `.notRegistered`, and clicking registers it. Only a failed change explains itself.
    static func loginItemSubtitle(_ state: AppState) -> String? {
        if state.loginItemStatus == .requiresApproval {
            return "Needs approval in System Settings"
        }
        return state.loginItemError
    }
}
