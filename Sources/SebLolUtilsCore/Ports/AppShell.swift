/// App-level effects that are not features: pasteboard, About panel, confirmation alerts, the welcome window, quitting.
@MainActor
public protocol AppShell: AnyObject {

    func copyToPasteboard(_ text: String)
    func showAboutPanel()
    /// Shows `confirmation` as a modal alert. true = the user chose the confirm button.
    func confirm(_ confirmation: EnableConfirmation) -> Bool
    /// Shows the welcome window (or brings it to the front when it is already open). Its buttons are handled by the
    /// window itself: "Open Menu" opens the status item's menu, "Done" closes the window.
    func showWelcome(_ content: WelcomeContent)
    /// Ends the process. Called after `AppController.shutdown()` has restored everything.
    func terminate()
    /// Ends the process and starts the app again once it has exited, with `arguments` as its launch arguments. Called
    /// after `AppController.shutdown()`.
    func relaunch(arguments: [String])
}
