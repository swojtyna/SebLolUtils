import SebLolUtilsCore
import SwiftUI

/// Renders `MenuModel` generically: one view per entry, Option alternates attached to the item they replace.
struct MenuContent: View {

    // MARK: - Properties

    let model: AppModel

    // MARK: - View

    var body: some View {
        let entries = MenuEntry.group(model.menu.items)
        ForEach(entries.indices, id: \.self) { index in
            entryView(entries[index])
        }
    }
}

// MARK: - Private

private extension MenuContent {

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
