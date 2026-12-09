import AppKit
import SebLolUtilsCore
import SwiftUI

/// One `MenuItemModel` as a native menu item. Text-only views become disabled items; a toggle with two texts becomes
/// a checkmark item with a subtitle.
struct MenuItemView: View {

    // MARK: - Properties

    let item: MenuItemModel
    let perform: (MenuAction) -> Void

    // MARK: - View

    var body: some View {
        switch item.kind {
        case let .statusLine(title, showsGameIcon):
            statusLine(title, showsGameIcon: showsGameIcon)
        case .info(let title):
            Text(title)
        case .sectionHeader(let title):
            // `MenuContent` draws headers as native `Section` titles; this is the fallback outside a section.
            Text(title)
        case let .toggle(title, subtitle, isOn, isEnabled, action):
            toggle(title, subtitle: subtitle, isOn: isOn, action: action)
                .disabled(!isEnabled)
        case let .warning(title, action):
            Button(title) { perform(action) }
        case let .standard(title, action, keyEquivalent):
            standard(title, action: action, keyEquivalent: keyEquivalent)
        case let .submenu(title, items):
            Menu(title) {
                ForEach(items.indices, id: \.self) { index in
                    Self(item: items[index], perform: perform)
                }
            }
        case .separator:
            Divider()
        }
    }
}

// MARK: - Private

private extension MenuItemView {

    enum Constants {

        static let gameSymbol = "gamecontroller"
    }

    /// An SF Symbol, never the game's own icon: reading it would load resources from the game bundle (rule 2).
    @ViewBuilder
    func statusLine(_ title: String, showsGameIcon: Bool) -> some View {
        if showsGameIcon {
            Label(title, systemImage: Constants.gameSymbol)
        } else {
            Text(title)
        }
    }

    func toggle(_ title: String, subtitle: String?, isOn: Bool, action: MenuAction) -> some View {
        let binding = Binding(get: { isOn }, set: { _ in perform(action) })
        return Toggle(isOn: binding) {
            Text(title)
            if let subtitle {
                Text(subtitle)
            }
        }
    }

    @ViewBuilder
    func standard(_ title: String, action: MenuAction, keyEquivalent: String?) -> some View {
        let button = Button(title) { perform(action) }
        if let key = keyEquivalent?.first {
            button.keyboardShortcut(KeyEquivalent(key))
        } else {
            button
        }
    }
}
