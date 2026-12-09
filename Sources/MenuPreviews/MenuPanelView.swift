import SebLolUtilsCore
import SwiftUI

/// The menu panel: the app's `MenuModel` grouped into entries like the app does, drawn on a rounded,
/// slightly translucent background.
struct MenuPanelView: View {

    // MARK: - Properties

    let model: MenuModel
    let isOptionHeld: Bool

    // MARK: - View

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(visibleItems.enumerated()), id: \.offset) { _, item in
                MenuRowView(item: item)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(5)
        .frame(minWidth: 230, alignment: .leading)
        .background(shape.fill(Color.white.opacity(0.86)))
        .overlay(shape.strokeBorder(Color.black.opacity(0.12), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
    }
}

// MARK: - Private

private extension MenuPanelView {

    /// Same grouping as the app's `MenuContent`: an alternate replaces its primary only while Option is held.
    var visibleItems: [MenuItemModel] {
        MenuEntry.group(model.items).map { entry in
            isOptionHeld ? entry.alternate ?? entry.primary : entry.primary
        }
    }
}
