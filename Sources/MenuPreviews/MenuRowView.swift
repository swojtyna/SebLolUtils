import SebLolUtilsCore
import SwiftUI

/// One `MenuItemModel` drawn like a native macOS menu item: checkmark column, 13 pt system font, gray disabled text,
/// subtitle under the title, key equivalent on the right.
struct MenuRowView: View {

    // MARK: - Properties

    let item: MenuItemModel

    // MARK: - View

    var body: some View {
        if case .sectionHeader(let title) = item.kind {
            Text(title)
                .font(.system(size: Constants.subtitleSize, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 5 + Constants.checkColumn)
                .padding(.top, 2)
                .frame(maxWidth: .infinity, minHeight: 20, alignment: .leading)
        } else if item.kind == .separator {
            Rectangle()
                .fill(Color.primary.opacity(0.1))
                .frame(height: 1)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
        } else {
            row
        }
    }
}

// MARK: - Private

private extension MenuRowView {

    enum Constants {

        static let titleSize: CGFloat = 13
        static let subtitleSize: CGFloat = 11
        static let checkColumn: CGFloat = 20
        static let disabledOpacity = 0.3
        static let gameSymbol = "gamecontroller"
    }

    var row: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            checkmark
                .frame(width: Constants.checkColumn, alignment: .center)
            if showsGameIcon {
                Image(systemName: Constants.gameSymbol)
                    .font(.system(size: Constants.titleSize))
                    .padding(.trailing, 6)
            }
            texts
            Spacer(minLength: 28)
            if let shortcut {
                Text(shortcut)
                    .font(.system(size: Constants.titleSize))
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(isEnabled ? Color.primary : Color.primary.opacity(Constants.disabledOpacity))
        .padding(.leading, 5)
        .padding(.trailing, 12)
        .padding(.vertical, 3)
        .frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)
    }

    @ViewBuilder
    var checkmark: some View {
        if case let .toggle(_, _, isOn, _, _) = item.kind, isOn {
            Image(systemName: "checkmark")
                .font(.system(size: 11, weight: .semibold))
        } else {
            Color.clear.frame(width: 1, height: 1)
        }
    }

    var texts: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: Constants.titleSize))
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: Constants.subtitleSize))
                    .foregroundStyle(isEnabled ? Color.secondary : Color.primary.opacity(Constants.disabledOpacity))
            }
        }
        .fixedSize()
    }

    var title: String {
        switch item.kind {
        case let .statusLine(title, _), let .info(title), let .toggle(title, _, _, _, _), let .warning(title, _),
             let .standard(title, _, _), let .sectionHeader(title), let .submenu(title, _):
            title
        case .separator:
            ""
        }
    }

    var subtitle: String? {
        guard case let .toggle(_, subtitle, _, _, _) = item.kind else { return nil }
        return subtitle
    }

    var shortcut: String? {
        if case .submenu = item.kind {
            return "›"
        }
        guard case let .standard(_, _, key) = item.kind, let key else { return nil }
        return "⌘" + key.uppercased()
    }

    var showsGameIcon: Bool {
        guard case let .statusLine(_, showsGameIcon) = item.kind else { return false }
        return showsGameIcon
    }

    var isEnabled: Bool {
        switch item.kind {
        case .statusLine, .info, .separator, .sectionHeader:
            false
        case let .toggle(_, _, _, isEnabled, _):
            isEnabled
        case .warning, .standard, .submenu:
            true
        }
    }
}
