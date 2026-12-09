import SwiftUI

/// A push button drawn in SwiftUI: `ImageRenderer` can't draw the AppKit-backed default button style, so the
/// previews swap this in from outside the app's views.
struct PreviewButtonStyle: ButtonStyle {

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13))
            .padding(.horizontal, 12)
            .frame(minWidth: 70, minHeight: 22)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.15), lineWidth: 0.5),
            )
            .shadow(color: .black.opacity(0.08), radius: 0.5, y: 0.5)
    }
}
