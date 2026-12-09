import SebLolUtilsCore
import SwiftUI

/// A crop of a desktop: wallpaper, menu bar with the app's real status icon (highlighted, as when its menu is open)
/// and the menu panel hanging below it.
struct PreviewCanvas: View {

    // MARK: - Properties

    let scenario: PreviewScenario

    // MARK: - View

    var body: some View {
        let model = MenuModel(state: scenario.state)
        VStack(alignment: .leading, spacing: 6) {
            Color.clear.frame(width: 1, height: Constants.barHeight)
            MenuPanelView(model: model, isOptionHeld: scenario.isOptionHeld)
        }
        .padding(.leading, Constants.leading)
        .padding(.trailing, 110)
        .padding(.bottom, 40)
        .background(alignment: .top) {
            Rectangle().fill(Color.white.opacity(0.18)).frame(height: Constants.barHeight)
        }
        .overlay(alignment: .topLeading) {
            menuBarItems(icon: model.icon)
        }
        .background(Self.wallpaper)
    }

    static let wallpaper = LinearGradient(
        colors: [Color(red: 0.30, green: 0.45, blue: 0.80), Color(red: 0.60, green: 0.42, blue: 0.78)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing,
    )
}

// MARK: - Private

private extension PreviewCanvas {

    enum Constants {

        static let barHeight: CGFloat = 24
        static let leading: CGFloat = 28
        static let iconPadding: CGFloat = 7
    }

    func menuBarItems(icon: IconState) -> some View {
        HStack(spacing: 14) {
            Image(nsImage: MenuBarIcon.image(for: icon, resources: PreviewResources.menuBarIcons))
                .renderingMode(.template)
                .padding(.horizontal, Constants.iconPadding)
                .frame(height: Constants.barHeight - 4)
                .background(Capsule().fill(Color.white.opacity(0.28)))
            Image(systemName: "wifi")
            Image(systemName: "battery.75percent")
            Text("Wed 9 Dec  21:37")
        }
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(.white)
        .frame(height: Constants.barHeight)
        .padding(.leading, Constants.leading - Constants.iconPadding)
    }
}
