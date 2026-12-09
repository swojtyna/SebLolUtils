import AppKit
import SebLolUtilsCore

/// The "Custom…" dialog as a modal `NSAlert`: width × height, display, centered or a position. Parsing and limits
/// live in Core (`CustomAreaForm`); invalid input shows the reason and asks again with the typed values kept.
public final class NSAlertCustomAreaPrompt: CustomAreaPrompt {

    // MARK: - Lifecycle

    public init() {}

    // MARK: - CustomAreaPrompt

    public func ask(_ draft: CustomAreaDraft) -> CustomAreaRequest? {
        let form = CustomAreaFormView(draft: draft)
        var message: String?
        while true {
            guard run(form: form, message: message) else {
                return nil
            }
            switch form.request() {
            case .success(let request):
                return request
            case .failure(let error):
                message = error.message
            }
        }
    }
}

// MARK: - Private

private extension NSAlertCustomAreaPrompt {

    enum Text {

        static let title = "Custom Lock Area"
        static let info = "Size in points (not pixels). The area is fitted to the display if larger."
        static let use = "Use Area"
        static let cancel = "Cancel"
    }

    /// true = confirmed.
    func run(form: CustomAreaFormView, message: String?) -> Bool {
        let alert = NSAlert()
        alert.messageText = Text.title
        alert.informativeText = message.map { "⚠︎ \($0)" } ?? Text.info
        alert.addButton(withTitle: Text.use)
        alert.addButton(withTitle: Text.cancel)
        alert.accessoryView = form.view
        alert.window.initialFirstResponder = form.firstField
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }
}
