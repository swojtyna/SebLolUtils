import SebLolUtilsCore
import Testing

@Suite("Menu model: several features")
struct MenuModelFeatureTests {

    private let rawMouse = FeatureDescriptor(id: .rawMouse, title: "Raw Mouse", offSubtitle: "Raw explainer")
    private let hotCorners = FeatureDescriptor(id: .hotCorners, title: "Disable Hot Corners", offSubtitle: "Corners")

    @Test("One toggle per registered feature, in order; unregistered features are not shown")
    func togglesInOrder() {
        let state = AppState(features: [
            FeatureRowState(descriptor: rawMouse, isEnabled: true),
            FeatureRowState(descriptor: hotCorners, isEnabled: false),
        ])

        let toggles = MenuModel(state: state).items.compactMap(toggleTitle)

        #expect(toggles == ["Raw Mouse", "Disable Hot Corners", "Launch at Login"])
    }

    @Test("No registered feature: no During a match section at all")
    func noFeaturesNoSection() {
        let items = MenuModel(state: AppState()).items

        #expect(!items.contains(MenuItemModel(.sectionHeader(title: "During a match"))))
        #expect(items.count(where: { $0.kind == .separator }) == 1)
    }

    @Test("Without its own subtitle a feature shows the explainer only while off and no game runs")
    func offSubtitleFallback() {
        let rows = [
            FeatureRowState(descriptor: rawMouse, isEnabled: true),
            FeatureRowState(descriptor: hotCorners, isEnabled: false),
        ]
        let match = LeagueState(match: .frontmost, isClientOpen: true)

        let noGame = MenuModel(state: AppState(features: rows))
        let inMatch = MenuModel(state: AppState(league: match, features: rows))

        #expect(subtitles(noGame) == [nil, "Corners"])
        #expect(subtitles(inMatch) == [nil, nil])
    }

    @Test("Notices and warnings of every feature, in feature order, before the login item warning")
    func noticesAndWarnings() {
        let rawWarning = MenuItemModel(.warning(title: "⚠︎ Raw", action: .feature(.rawMouse, .retry)))
        let cornersWarning = MenuItemModel(.warning(title: "⚠︎ Corners", action: .feature(.hotCorners, .retry)))
        let rows = [
            row(rawMouse, FeaturePresentation(warnings: [rawWarning], notice: "Raw notice")),
            row(hotCorners, FeaturePresentation(warnings: [cornersWarning], notice: "Corners notice")),
        ]
        let state = AppState(features: rows, loginItemStatus: .requiresApproval)

        let items = MenuModel(state: state).items

        #expect(Array(items[1 ... 2]) == [
            MenuItemModel(.info(title: "Raw notice")),
            MenuItemModel(.info(title: "Corners notice")),
        ])
        #expect(Array(items[4 ... 6]) == [
            rawWarning,
            cornersWarning,
            MenuItemModel(.warning(title: "⚠︎ Allow SebLolUtils in Login Items…", action: .openLoginItemsSettings)),
        ])
    }

    @Test(
        "Icon: badge if any feature needs attention, else filled if any is active",
        arguments: [
            ([FeatureActivity.idle, .idle], IconState.idle),
            ([.idle, .active], .holding),
            ([.active, .attention], .error),
        ] as [([FeatureActivity], IconState)],
    )
    func iconAggregation(activities: [FeatureActivity], expected: IconState) {
        let rows = zip([rawMouse, hotCorners], activities).map { descriptor, activity in
            FeatureRowState(
                descriptor: descriptor,
                isEnabled: true,
                presentation: FeaturePresentation(activity: activity),
            )
        }

        #expect(MenuModel(state: AppState(features: rows)).icon == expected)
    }
}

// MARK: - Helpers

private extension MenuModelFeatureTests {

    func row(_ descriptor: FeatureDescriptor, _ presentation: FeaturePresentation) -> FeatureRowState {
        FeatureRowState(descriptor: descriptor, isEnabled: true, presentation: presentation)
    }

    func toggleTitle(_ item: MenuItemModel) -> String? {
        guard case let .toggle(title, _, _, _, _) = item.kind else {
            return nil
        }
        return title
    }

    func subtitles(_ model: MenuModel) -> [String?] {
        model.items.compactMap { item -> String?? in
            guard case let .toggle(_, subtitle, _, _, action) = item.kind, case .toggle = action else {
                return nil
            }
            return .some(subtitle)
        }
    }
}
