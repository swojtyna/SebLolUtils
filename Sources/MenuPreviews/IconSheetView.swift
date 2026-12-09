import SebLolUtilsCore
import SwiftUI

/// The three menu bar glyphs from the app's `MenuBarIcon`, each on a light and a dark menu bar, with what it means.
struct IconSheetView: View {

    // MARK: - View

    var body: some View {
        HStack(alignment: .top, spacing: 28) {
            ForEach(Self.states, id: \.label) { entry in
                cell(entry.state, label: entry.label)
            }
        }
        .padding(24)
        .background(Color.white)
    }
}

// MARK: - Private

private extension IconSheetView {

    struct Entry {

        let state: IconState
        let label: String
    }

    static let states: [Entry] = [
        Entry(state: .idle, label: "Idle: nothing changed"),
        Entry(state: .holding, label: "Raw Mouse active"),
        Entry(state: .error, label: "Needs attention"),
    ]

    func cell(_ state: IconState, label: String) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 0) {
                bar(state, background: Color(white: 0.93), foreground: .black)
                bar(state, background: Color(white: 0.16), foreground: .white)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
    }

    func bar(_ state: IconState, background: Color, foreground: Color) -> some View {
        Image(nsImage: MenuBarIcon.image(for: state))
            .renderingMode(.template)
            .foregroundStyle(foreground)
            .frame(width: 64, height: 30)
            .background(background)
    }
}
