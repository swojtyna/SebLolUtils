import SebLolUtilsCore

final class SpyAppShell: AppShell {

    private(set) var copied: [String] = []
    private(set) var aboutShown = 0
    private(set) var terminated = 0
    private(set) var confirmations: [EnableConfirmation] = []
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

    func terminate() {
        onTerminate?()
        terminated += 1
    }
}
