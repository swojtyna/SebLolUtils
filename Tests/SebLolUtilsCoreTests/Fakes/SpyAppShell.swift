import SebLolUtilsCore

final class SpyAppShell: AppShell {

    private(set) var copied: [String] = []
    private(set) var aboutShown = 0
    private(set) var terminated = 0
    private(set) var relaunched = 0
    /// The launch arguments of every relaunch.
    private(set) var relaunchArguments: [[String]] = []
    private(set) var confirmations: [EnableConfirmation] = []
    private(set) var welcomes: [WelcomeContent] = []
    /// What the user answers in a confirmation alert.
    var confirms = true
    /// Runs inside `terminate()`, to check what happened before it.
    var onTerminate: (() -> Void)?

    func copyToPasteboard(_ text: String) {
        copied.append(text)
    }

    func showAboutPanel() {
        aboutShown += 1
    }

    func confirm(_ confirmation: EnableConfirmation) -> Bool {
        confirmations.append(confirmation)
        return confirms
    }

    func showWelcome(_ content: WelcomeContent) {
        welcomes.append(content)
    }

    func terminate() {
        onTerminate?()
        terminated += 1
    }

    func relaunch(arguments: [String]) {
        onTerminate?()
        relaunched += 1
        relaunchArguments.append(arguments)
    }
}
