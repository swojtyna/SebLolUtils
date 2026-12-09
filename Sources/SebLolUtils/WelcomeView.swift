import SebLolUtilsCore
import SwiftUI

/// The one-screen welcome window: what the app does, the features with the permission each needs, where the icon
/// lives, the safety line, and Open Menu / Done. Pure rendering of `WelcomeContent`; the README previews draw it too.
struct WelcomeView: View {

    // MARK: - Properties

    let content: WelcomeContent
    let onOpenMenu: () -> Void
    let onDone: () -> Void

    // MARK: - View

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            featureList
            VStack(alignment: .leading, spacing: 8) {
                note(content.menuBarHint, symbol: Constants.menuBarSymbol)
                note(content.permissionNote, symbol: Constants.permissionSymbol)
                note(content.safety, symbol: Constants.safetySymbol)
            }
            buttons
        }
        .padding(.horizontal, 24)
        .padding(.top, Constants.topInset)
        .padding(.bottom, 20)
        .frame(width: Constants.width)
    }
}

// MARK: - Private

private extension WelcomeView {

    enum Constants {

        static let width: CGFloat = 500
        /// Room for the window buttons: the title bar is transparent and the content runs under it.
        static let topInset: CGFloat = 36
        static let appSymbol = "computermouse"
        static let menuBarSymbol = "menubar.arrow.up.rectangle"
        static let permissionSymbol = "lock"
        static let safetySymbol = "checkmark.shield"
        static let experimental = "Experimental"
    }

    var header: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: Constants.appSymbol)
                .font(.system(size: 30, weight: .regular))
                .frame(width: 40)
            VStack(alignment: .leading, spacing: 6) {
                Text(content.title)
                    .font(.system(size: 18, weight: .semibold))
                Text(content.intro)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    var featureList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(content.features.indices, id: \.self) { index in
                if index > 0 {
                    Divider()
                }
                featureRow(content.features[index])
            }
        }
        .padding(.horizontal, 12)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))
    }

    func featureRow(_ feature: WelcomeFeature) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(feature.title)
                        .font(.system(size: 12, weight: .semibold))
                    if feature.isExperimental {
                        tag(Constants.experimental)
                    }
                }
                Text(feature.summary)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(feature.permission)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 7)
    }

    func tag(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.orange)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .overlay(Capsule().strokeBorder(Color.orange.opacity(0.6), lineWidth: 0.5))
    }

    func note(_ text: String, symbol: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 16)
            Text(text)
                .font(.system(size: 11))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    var buttons: some View {
        HStack {
            Spacer()
            Button(content.openMenuTitle, action: onOpenMenu)
            Button(content.doneTitle, action: onDone)
                .keyboardShortcut(.defaultAction)
        }
    }
}
