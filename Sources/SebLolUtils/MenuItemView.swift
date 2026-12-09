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
        case let .toggle(title, subtitle, isOn, isEnabled, action):
            toggle(title, subtitle: subtitle, isOn: isOn, action: action)
                .disabled(!isEnabled)
        case let .warning(title, action):
            Button(title) { perform(action) }
        case let .standard(title, action, keyEquivalent):
            standard(title, action: action, keyEquivalent: keyEquivalent)
        case .separator:
            Divider()
        }
    }
}

// MARK: - Private

private extension MenuItemView {

    @ViewBuilder
    func statusLine(_ title: String, showsGameIcon: Bool) -> some View {
        if showsGameIcon, let icon = LeagueIcon.image() {
            Label { Text(title) } icon: { Image(nsImage: icon) }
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
