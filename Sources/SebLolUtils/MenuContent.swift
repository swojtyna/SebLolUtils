import SebLolUtilsCore
import SwiftUI

/// Renders `MenuModel` generically: one SwiftUI `Section` per `MenuSection` (headers become native section titles,
/// sections are separated by the menu), one view per entry, Option alternates attached to the item they replace.
struct MenuContent: View {

    // MARK: - Properties

    let model: AppModel

    // MARK: - View

    var body: some View {
        let sections = MenuSection.split(MenuEntry.group(model.menu.items))
        ForEach(sections.indices, id: \.self) { index in
            sectionView(sections[index])
        }
    }
}

// MARK: - Private

private extension MenuContent {

    @ViewBuilder
    func sectionView(_ section: MenuSection) -> some View {
        if let header = section.header {
            Section(header) {
                entriesView(section.entries)
            }
        } else {
            Section {
                entriesView(section.entries)
            }
        }
    }

    func entriesView(_ entries: [MenuEntry]) -> some View {
        ForEach(entries.indices, id: \.self) { index in
            entryView(entries[index])
        }
    }

    /// `modifierKeyAlternate` needs macOS 15; on macOS 14 the Option-only items are not shown.
    @ViewBuilder
    func entryView(_ entry: MenuEntry) -> some View {
        let primary = MenuItemView(item: entry.primary, perform: model.perform)
        if #available(macOS 15, *), let alternate = entry.alternate {
            primary.modifierKeyAlternate(.option) {
                MenuItemView(item: alternate, perform: model.perform)
            }
        } else {
            primary
        }
    }
}
