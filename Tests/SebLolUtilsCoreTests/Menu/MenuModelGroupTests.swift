import SebLolUtilsCore
import Testing

@Suite("Menu model: feature groups")
struct MenuModelGroupTests {

    private let descriptors = [
        RawMouseMenuText.descriptor, CursorLockMenuText.descriptor, HotCornersMenuText.descriptor,
        ShakeToLocateMenuText.descriptor, CursorRestoreMenuText.descriptor, SystemShortcutsMenuText.descriptor,
    ]

    @Test("Six features under Mouse, Stop macOS interrupting and Experimental, each closed by a separator")
    func sixFeatures() {
        let state = AppState(features: descriptors.map { FeatureRowState(descriptor: $0, isEnabled: false) })

        let lines = MenuModel(state: state).items.compactMap(outline)

        #expect(lines == [
            "status", "---",
            "# Mouse", "Raw Mouse in Game", "Cursor Lock", "---",
            "# Stop macOS interrupting", "Disable Hot Corners", "Disable Shake to Locate", "Block System Shortcuts",
            "---",
            "# Experimental", "Restore League Cursor", "---",
            "Launch at Login", "About SebLolUtils", "Quit SebLolUtils",
        ])
    }

    @Test("A group without registered features has no header; registration order is kept inside a group")
    func emptyGroupLeftOut() {
        let state = AppState(features: [
            FeatureRowState(descriptor: CursorRestoreMenuText.descriptor, isEnabled: false),
            FeatureRowState(descriptor: CursorLockMenuText.descriptor, isEnabled: false),
            FeatureRowState(descriptor: RawMouseMenuText.descriptor, isEnabled: false),
        ])

        let lines = MenuModel(state: state).items.compactMap(outline)

        #expect(Array(lines[2 ..< 8]) == [
            "# Mouse", "Cursor Lock", "Raw Mouse in Game", "---", "# Experimental", "Restore League Cursor",
        ])
    }

    @Test("Every group header is short and distinct")
    func groupTitles() {
        let titles = FeatureGroup.allCases.map(\.title)

        #expect(titles == ["Mouse", "Stop macOS interrupting", "Experimental"])
    }
}

// MARK: - Helpers

private extension MenuModelGroupTests {

    /// One line per visible item: "# header", "---", toggle and plain titles, "title ›" for a submenu.
    func outline(_ item: MenuItemModel) -> String? {
        guard !item.isAlternate else {
            return nil
        }
        switch item.kind {
        case .statusLine:
            return "status"
        case .sectionHeader(let title):
            return "# " + title
        case .separator:
            return "---"
        case let .toggle(title, _, _, _, _), let .standard(title, _, _):
            return title
        case let .submenu(title, _):
            return title + " ›"
        case .info, .warning:
            return nil
        }
    }
}
