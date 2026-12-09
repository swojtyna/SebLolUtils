import SebLolUtilsCore
import Testing

/// Every feature subtitle stays short (the longest item sets the menu's width) and uses "·" as the only separator
/// (R2 F3b).
@Suite("Menu text: subtitle length and separators")
struct MenuTextLengthTests {

    private let leagues = [
        LeagueState(match: .notRunning, isClientOpen: false),
        LeagueState(match: .notRunning, isClientOpen: true),
        LeagueState(match: .background, isClientOpen: true),
        LeagueState(match: .frontmost, isClientOpen: true),
    ]
    private let maxLength = 45

    @Test("Every subtitle of every feature in every status is at most 45 characters, without en dashes")
    func subtitlesAreShort() {
        let subtitles = descriptorSubtitles + leagues.flatMap(subtitles(in:))

        let tooLong = subtitles.filter { $0.count > maxLength || $0.contains("–") }

        #expect(subtitles.count > 60)
        #expect(tooLong.isEmpty)
    }
}

// MARK: - Helpers

private extension MenuTextLengthTests {

    var descriptorSubtitles: [String] {
        [
            RawMouseMenuText.descriptor, CursorLockMenuText.descriptor, HotCornersMenuText.descriptor,
            ShakeToLocateMenuText.descriptor, CursorRestoreMenuText.descriptor, SystemShortcutsMenuText.descriptor,
        ].compactMap(\.offSubtitle)
    }

    func subtitles(in league: LeagueState) -> [String] {
        [true, false].flatMap { isEnabled in
            let presentations = rawMouse(isEnabled, league) + hotCorners(isEnabled, league)
                + shake(isEnabled, league) + restore(isEnabled, league) + shortcuts(isEnabled, league)
                + cursorLock(isEnabled, league)
            return presentations.flatMap(texts(of:))
        }
    }

    func rawMouse(_ isEnabled: Bool, _ league: LeagueState) -> [FeaturePresentation] {
        let statuses: [RawMouseStatus] = [
            .off, .waitingForGame, .active(deviceCount: 0), .active(deviceCount: 1), .writeFailed, .restorePending,
            .conflict(deviceName: "M", suspectedApps: []),
        ]
        return statuses.map {
            RawMouseMenuText.presentation(isEnabled: isEnabled, status: $0, notice: nil, league: league)
        }
    }

    func hotCorners(_ isEnabled: Bool, _ league: LeagueState) -> [FeaturePresentation] {
        let statuses: [HotCornersStatus] = [
            .off, .waitingForGame, .applyDeferred, .paused, .active(count: 0), .active(count: 2),
            .restoreDeferred(count: 2), .noJournal, .managed, .applyFailed, .restorePending,
        ]
        return statuses.map {
            HotCornersMenuText.presentation(isEnabled: isEnabled, status: $0, notice: nil, league: league)
        }
    }

    func shake(_ isEnabled: Bool, _ league: LeagueState) -> [FeaturePresentation] {
        let statuses: [ShakeToLocateStatus] = [
            .unavailable, .idle, .active, .alreadyOff, .unrecognizedSetting, .applyFailed, .noJournal, .restorePending,
        ]
        return statuses.map {
            ShakeToLocateMenuText.presentation(isEnabled: isEnabled, status: $0, notice: nil, league: league)
        }
    }

    func restore(_ isEnabled: Bool, _ league: LeagueState) -> [FeaturePresentation] {
        [CursorRestoreStatus.idle, .watching, .stopped].map {
            CursorRestoreMenuText.presentation(isEnabled: isEnabled, status: $0, league: league)
        }
    }

    func shortcuts(_ isEnabled: Bool, _ league: LeagueState) -> [FeaturePresentation] {
        let statuses: [SystemShortcutsStatus] = [
            .idle, .active(count: 12), .applyFailed(count: 12), .conflict(count: 12), .restorePending,
        ]
        return [Set(ShortcutGroup.allCases), []].flatMap { groups in
            statuses.map {
                SystemShortcutsMenuText.presentation(
                    isEnabled: isEnabled,
                    status: $0,
                    notice: nil,
                    blockedGroups: groups,
                    league: league,
                )
            }
        }
    }

    func cursorLock(_ isEnabled: Bool, _ league: LeagueState) -> [FeaturePresentation] {
        let statuses: [CursorLockStatus] = [.off, .waitingForGame, .needsPermission, .noWindow, .deferred, .tapFailed]
        let context = FeatureContext(league: league, isEnabled: isEnabled)
        return statuses.map {
            CursorLockMenuText.presentation(
                context: context,
                status: $0,
                setting: .gameWindow,
                gameDisplay: nil,
                notice: nil,
            )
        }
    }

    /// The subtitle plus the subtitles of option rows, submenus included.
    func texts(of presentation: FeaturePresentation) -> [String] {
        [presentation.subtitle].compactMap(\.self) + presentation.options.flatMap(subtitles(of:))
    }

    func subtitles(of item: MenuItemModel) -> [String] {
        switch item.kind {
        case let .toggle(_, subtitle, _, _, _):
            [subtitle].compactMap(\.self)
        case let .submenu(_, items):
            items.flatMap(subtitles(of:))
        default:
            []
        }
    }
}
