/// App-level effects the menu triggers that are not features: pasteboard, About panel, quitting.
@MainActor
public protocol AppShell: AnyObject {

    func copyToPasteboard(_ text: String)
    func showAboutPanel()
    /// Ends the process. Called after `AppController.shutdown()` has restored everything.
    func terminate()
}
