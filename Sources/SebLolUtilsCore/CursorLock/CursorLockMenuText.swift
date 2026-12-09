/// Cursor Lock's menu text: descriptor, subtitle, warning, the "Lock Area" submenu and the permission explainer.
public enum CursorLockMenuText {

    public static let descriptor = FeatureDescriptor(
        id: .cursorLock,
        title: "Cursor Lock",
        group: .mouse,
        offSubtitle: "Keeps the cursor inside the game window",
        permissions: [.inputMonitoring],
    )

    /// `FeatureCommand.toggleOption` key of the edge inset option (ADR-023).
    public static let edgeInsetOptionID = "edgeInset"

    /// Shown under the toggle while Input Monitoring is missing: why macOS asks, in plain words.
    public static let permissionExplainer = [
        "Input Monitoring lets it watch the pointer",
        "It never reads typing or changes input",
    ]

    // MARK: - Public

    public static func presentation(
        context: FeatureContext,
        status: CursorLockStatus,
        setting: LockAreaSetting,
        gameDisplay: LockDisplay?,
        notice: String?,
        isEdgeInsetOn: Bool = false,
    ) -> FeaturePresentation {
        FeaturePresentation(
            subtitle: subtitle(status, league: context.league),
            warnings: status == .tapFailed ? [retryWarning] : [],
            notice: notice,
            options: context.isEnabled
                ? rows(
                    context: context,
                    status: status,
                    setting: setting,
                    display: gameDisplay,
                    isEdgeInsetOn: isEdgeInsetOn,
                )
                : [],
            activity: activity(status),
        )
    }

    /// "Lock Area: Game window 1920×1080 on DELL P2415Q".
    public static func areaTitle(setting: LockAreaSetting, area: LockArea?) -> String {
        "Lock Area: " + areaDescription(setting: setting, area: area)
    }

    public static func areaDescription(setting: LockAreaSetting, area: LockArea?) -> String {
        let size = area.map { " " + sizeText($0.rect) } ?? ""
        let display = area?.display.map { " on \($0.name)" } ?? ""
        let fitted = area?.isClampedToDisplay == true ? " (fitted to display)" : ""
        switch (setting.kind, LockAreaPreset.matching(setting)) {
        case (.gameWindow, _):
            return "Game window" + size + display
        case (.wholeDisplay, _):
            return "Whole display" + size + display
        case (.size(_, _, .centered), .size):
            return (area.map { sizeText($0.rect) } ?? "Fixed size") + ", centered" + display + fitted
        case (.size, _):
            return "Custom" + size + display + fitted
        }
    }
}

// MARK: - Private

private extension CursorLockMenuText {

    enum Text {

        static let locked = "Active · cursor kept in the lock area"
        static let noWindow = "Looking for the game window"
        static let deferred = "Starts when you release the mouse button"
        static let tapFailed = "Failed · the cursor is free"
        static let lobby = "Applies when the match starts"
        static let background = "Paused while the game is in the background"
        static let retry = "⚠︎ Cursor Lock failed · Try Again"
        static let custom = "Custom…"
        static let edgeInset = "Keep 2 pt Off Top & Shared Edges"
        static let edgeInsetSubtitle = "Avoids the cursor bug · no edge pan there"
    }

    static var retryWarning: MenuItemModel {
        MenuItemModel(.warning(title: Text.retry, action: .feature(.cursorLock, .retry)))
    }

    static func subtitle(_ status: CursorLockStatus, league: LeagueState) -> String? {
        switch status {
        case .locked:
            Text.locked
        case .noWindow:
            Text.noWindow
        case .deferred:
            Text.deferred
        case .tapFailed:
            Text.tapFailed
        case .waitingForGame:
            waitingSubtitle(league)
        case .off, .needsPermission:
            nil
        }
    }

    /// Same wording as the other features while on and waiting for the match.
    static func waitingSubtitle(_ league: LeagueState) -> String? {
        switch league.match {
        case .background:
            Text.background
        case .notRunning:
            league.isClientOpen ? Text.lobby : nil
        case .frontmost:
            nil
        }
    }

    static func activity(_ status: CursorLockStatus) -> FeatureActivity {
        switch status {
        case .locked:
            .active
        case .tapFailed:
            .attention
        case .off, .waitingForGame, .needsPermission, .noWindow, .deferred:
            .idle
        }
    }

    static func rows(
        context: FeatureContext,
        status: CursorLockStatus,
        setting: LockAreaSetting,
        display: LockDisplay?,
        isEdgeInsetOn: Bool,
    ) -> [MenuItemModel] {
        let explainer = context.hasPermissions ? [] : permissionExplainer.map { MenuItemModel(.info(title: $0)) }
        var area: LockArea?
        if case .locked(let locked) = status {
            area = locked
        }
        let submenu = MenuItemModel(.submenu(
            title: areaTitle(setting: setting, area: area),
            items: presetItems(selected: LockAreaPreset.matching(setting), display: display)
                + [MenuItemModel(.separator), edgeInsetItem(isOn: isEdgeInsetOn)],
        ))
        return explainer + [submenu]
    }

    /// Game window, Whole display, the sizes that fit the game's display (all while unknown), Custom….
    static func presetItems(selected: LockAreaPreset, display: LockDisplay?) -> [MenuItemModel] {
        let sizes = LockAreaPreset.sizes.filter { preset in
            guard case let .size(width, height) = preset, let bounds = display?.bounds else {
                return true
            }
            return width <= bounds.width && height <= bounds.height
        }
        let presets = [LockAreaPreset.gameWindow, .wholeDisplay] + sizes
        let items = presets.map { item($0, selected: selected) }
        return items + [MenuItemModel(.separator), item(.custom, selected: selected)]
    }

    static func edgeInsetItem(isOn: Bool) -> MenuItemModel {
        MenuItemModel(.toggle(
            title: Text.edgeInset,
            subtitle: Text.edgeInsetSubtitle,
            isOn: isOn,
            isEnabled: true,
            action: .feature(.cursorLock, .toggleOption(edgeInsetOptionID)),
        ))
    }

    static func item(_ preset: LockAreaPreset, selected: LockAreaPreset) -> MenuItemModel {
        MenuItemModel(.toggle(
            title: title(preset),
            subtitle: nil,
            isOn: preset == selected,
            isEnabled: true,
            action: .feature(.cursorLock, .toggleOption(preset.id)),
        ))
    }

    static func title(_ preset: LockAreaPreset) -> String {
        switch preset {
        case .gameWindow:
            "Game Window"
        case .wholeDisplay:
            "Whole Display"
        case let .size(width, height):
            "\(Int(width)) × \(Int(height))"
        case .custom:
            Text.custom
        }
    }

    static func sizeText(_ rect: ScreenRect) -> String {
        "\(Int(rect.width))×\(Int(rect.height))"
    }
}
