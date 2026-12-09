import AppKit

/// Owns the model for the whole process and connects the termination paths to `AppModel.shutdown()`.
final class AppDelegate: NSObject, NSApplicationDelegate {

    // MARK: - Properties

    let model = AppModel()
    private var signals: SignalTermination?

    // MARK: - NSApplicationDelegate

    func applicationDidFinishLaunching(_ notification: Notification) {
        signals = SignalTermination { [model] in
            model.shutdown()
            exit(0)
        }
        model.launch()
    }

    /// Quit from the menu, logout, or removing the menu bar item: restore synchronously before the process ends.
    func applicationWillTerminate(_ notification: Notification) {
        model.shutdown()
    }
}
