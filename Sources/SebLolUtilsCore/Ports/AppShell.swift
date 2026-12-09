/// App-level effects the menu triggers that are not features: pasteboard, About panel, confirmation alerts, quitting.
@MainActor
public protocol AppShell: AnyObject {

    func copyToPasteboard(_ text: String)
    func showAboutPanel()
    /// Shows `confirmation` as a modal alert. true = the user chose the confirm button.
    func confirm(_ confirmation: EnableConfirmation) -> Bool
    /// Ends the process. Called after `AppController.shutdown()` has restored everything.
    func terminate()
}
