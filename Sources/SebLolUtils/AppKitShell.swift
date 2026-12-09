import AppKit
import SebLolUtilsCore

/// `AppShell` over AppKit: general pasteboard, the standard About panel, `NSAlert`, the welcome window,
/// `NSApplication.terminate`, relaunch.
final class AppKitShell: AppShell {

    // MARK: - Properties

    private let welcome = WelcomeWindowController()

    // MARK: - AppShell

    func copyToPasteboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    /// A menu bar app is never active on its own, so it activates first or the panel opens behind other windows.
    func showAboutPanel() {
        NSApplication.shared.activate()
        NSApplication.shared.orderFrontStandardAboutPanel(options: [.credits: Self.credits])
    }

    /// Activates first, like the About panel, so the alert is not hidden behind the frontmost app.
    func confirm(_ confirmation: EnableConfirmation) -> Bool {
        NSApplication.shared.activate()
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = confirmation.title
        alert.informativeText = confirmation.message
        alert.addButton(withTitle: confirmation.confirmTitle)
        alert.addButton(withTitle: confirmation.cancelTitle)
        return alert.runModal() == .alertFirstButtonReturn
    }

    func showWelcome(_ content: WelcomeContent) {
        welcome.show(content)
    }

    func terminate() {
        NSApplication.shared.terminate(nil)
    }

    /// A small shell waits until this process has exited, then opens the bundle again with `arguments`, so the new copy
    /// never meets the old one (the single-instance guard would make it quit). Outside an app bundle (`swift run`) it
    /// only quits.
    func relaunch(arguments: [String]) {
        let bundle = Bundle.main.bundleURL
        if bundle.pathExtension == "app" {
            let waiter = Process()
            waiter.executableURL = URL(fileURLWithPath: "/bin/sh")
            waiter.arguments = [
                "-c", Constants.relaunchScript, "relaunch",
                String(ProcessInfo.processInfo.processIdentifier), bundle.path,
            ] + arguments
            try? waiter.run()
        }
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - Private

private extension AppKitShell {

    enum Constants {

        static let relaunchScript = "while /bin/kill -0 \"$1\" 2>/dev/null; do /bin/sleep 0.2; done; "
            + "bundle=\"$2\"; shift 2; "
            + "if [ $# -gt 0 ]; then /usr/bin/open \"$bundle\" --args \"$@\"; else /usr/bin/open \"$bundle\"; fi"
        static let repository = "https://github.com/swojtyna/SebLolUtils"
        static let disclaimer = "SebLolUtils isn't endorsed by Riot Games and doesn't reflect the views or opinions "
            + "of Riot Games or anyone officially involved in producing or managing Riot Games properties. "
            + "Riot Games and all associated properties are trademarks or registered trademarks of Riot Games, Inc."
    }

    static var credits: NSAttributedString {
        let text = NSMutableAttributedString(
            string: Constants.repository + "\n\n",
            attributes: [.link: Constants.repository, .font: NSFont.systemFont(ofSize: 11)],
        )
        text.append(NSAttributedString(
            string: Constants.disclaimer,
            attributes: [.font: NSFont.systemFont(ofSize: 10), .foregroundColor: NSColor.secondaryLabelColor],
        ))
        return text
    }
}
