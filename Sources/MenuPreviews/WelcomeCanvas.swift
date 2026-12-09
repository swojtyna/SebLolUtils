import SebLolUtilsCore
import SwiftUI

/// The welcome window as the app shows it: the app's `WelcomeView` in a window frame with a transparent, untitled
/// title bar, on the same wallpaper as the menu previews.
struct WelcomeCanvas: View {

    // MARK: - View

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        WelcomeView(content: .standard, onOpenMenu: {}, onDone: {})
            .buttonStyle(PreviewButtonStyle())
            .overlay(alignment: .top) { titleBar }
        .background(shape.fill(Color(white: 0.97)))
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.black.opacity(0.15), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.3), radius: 18, y: 10)
        .padding(40)
        .background(PreviewCanvas.wallpaper)
    }
}

// MARK: - Private

private extension WelcomeCanvas {

    var titleBar: some View {
        HStack(spacing: 8) {
            Circle().fill(Color(red: 1, green: 0.37, blue: 0.34))
            Circle().fill(Color(white: 0.82))
            Circle().fill(Color(white: 0.82))
            Spacer()
        }
        .frame(height: 12)
        .padding(.leading, 12)
        .frame(height: 28)
        .frame(maxWidth: .infinity)
    }
}
