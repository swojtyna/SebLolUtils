import SebLolUtilsCore
import SwiftUI

/// Started from `main.swift`.
struct SebLolUtilsApp: App {

    // MARK: - Properties

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    // MARK: - Scene

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: appDelegate.model)
        } label: {
            let icon = appDelegate.model.menu.icon
            Image(nsImage: MenuBarIcon.image(for: icon))
                .accessibilityLabel(MenuBarIcon.accessibilityLabel(for: icon))
        }
        .menuBarExtraStyle(.menu)
    }
}
