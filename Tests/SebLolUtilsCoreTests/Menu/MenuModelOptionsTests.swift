import SebLolUtilsCore
import Testing

@Suite("Menu model: feature options")
struct MenuModelOptionsTests {

    private let shortcuts = FeatureDescriptor(id: .systemShortcuts, title: "Block System Shortcuts")
    private let rawMouse = FeatureDescriptor(id: .rawMouse, title: "Raw Mouse")

    @Test("A feature's options follow its toggle and its Option alternate, before the next feature")
    func optionsAfterToggle() {
        let alternate = MenuItemModel(
            .standard(title: "Restore Now", action: .feature(.systemShortcuts, .restoreNow), keyEquivalent: nil),
            isAlternate: true,
        )
        let options = MenuItemModel(.submenu(title: "Shortcuts to Block", items: [optionToggle]))
        let state = AppState(features: [
            FeatureRowState(
                descriptor: shortcuts,
                isEnabled: true,
                presentation: FeaturePresentation(alternate: alternate, options: [options]),
            ),
            FeatureRowState(descriptor: rawMouse, isEnabled: false),
        ])

        let items = MenuModel(state: state).items
        let toggleIndex = items.firstIndex { toggleTitle($0) == "Block System Shortcuts" } ?? 0

        #expect(items[toggleIndex + 1] == alternate)
        #expect(items[toggleIndex + 2] == options)
        #expect(toggleTitle(items[toggleIndex + 3]) == "Raw Mouse")
    }

    @Test("A submenu entry is grouped as its own entry and keeps the alternate on the toggle")
    func groupedEntries() {
        let toggle = MenuItemModel(.toggle(
            title: "A",
            subtitle: nil,
            isOn: false,
            isEnabled: true,
            action: .toggle(.systemShortcuts),
        ))
        let alternate = MenuItemModel(.standard(title: "Alt", action: .about, keyEquivalent: nil), isAlternate: true)
        let submenu = MenuItemModel(.submenu(title: "Options", items: []))

        let entries = MenuEntry.group([toggle, alternate, submenu])

        #expect(entries == [MenuEntry(primary: toggle, alternate: alternate), MenuEntry(primary: submenu)])
    }
}

// MARK: - Helpers

private extension MenuModelOptionsTests {

    var optionToggle: MenuItemModel {
        MenuItemModel(.toggle(
            title: "Spotlight",
            subtitle: nil,
            isOn: true,
            isEnabled: true,
            action: .feature(.systemShortcuts, .toggleOption("spotlight")),
        ))
    }

    func toggleTitle(_ item: MenuItemModel) -> String? {
        guard case let .toggle(title, _, _, _, _) = item.kind else {
            return nil
        }
        return title
    }
}
