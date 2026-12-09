import AppKit
import SebLolUtilsCore
import SwiftUI

/// Owns the welcome window: at most one, brought to the front when asked again. "Open Menu" closes it and clicks the
/// app's status item, the same as the user clicking the icon; "Done" closes it.
final class WelcomeWindowController: NSObject, NSWindowDelegate {

    // MARK: - Properties

    private var window: NSWindow?

    // MARK: - Public

    /// A menu bar app is never active on its own: activate first or the window opens behind other apps.
    func show(_ content: WelcomeContent) {
        NSApplication.shared.activate()
        let window = window ?? makeWindow(content)
        self.window = window
        window.makeKeyAndOrderFront(nil)
    }

    // MARK: - NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        window = nil
    }
}

// MARK: - Private

private extension WelcomeWindowController {

    enum Constants {

        static let statusBarWindowClass = "NSStatusBarWindow"
    }

    func makeWindow(_ content: WelcomeContent) -> NSWindow {
        let view = WelcomeView(
            content: content,
            onOpenMenu: { [weak self] in self?.openMenu() },
            onDone: { [weak self] in self?.window?.close() },
        )
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.title = content.title
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }

    /// The status item's button lives in a status bar window of this app; clicking it opens the menu. Done on the
    /// next turn of the run loop, after the window has closed. Nothing happens when the icon is hidden.
    func openMenu() {
        window?.close()
        DispatchQueue.main.async {
            Self.statusItemButton()?.performClick(nil)
        }
    }

    static func statusItemButton() -> NSButton? {
        NSApplication.shared.windows
            .filter { $0.className == Constants.statusBarWindowClass }
            .compactMap { $0.contentView.flatMap(firstButton(in:)) }
            .first
    }

    static func firstButton(in view: NSView) -> NSButton? {
        if let button = view as? NSButton {
            return button
        }
        return view.subviews.lazy.compactMap(firstButton(in:)).first
    }
}
