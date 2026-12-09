import AppKit

/// Owns the model for the whole process and connects the termination paths to `AppModel.shutdown()`.
/// A second copy of the app exits in `init`, before the model (and any adapter) exists, after asking the first copy
/// to show its welcome window.
final class AppDelegate: NSObject, NSApplicationDelegate {

    // MARK: - Properties

    lazy var model = AppModel()
    private var signals: SignalTermination?

    // MARK: - Lifecycle

    override init() {
        SingleInstanceGuard.exitIfAnotherCopyRuns(bundleID: AppModel.bundleID)
        super.init()
    }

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
