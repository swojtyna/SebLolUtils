/// The small "Custom…" dialog: width × height, display, centered or offset. nil = cancelled.
@MainActor
public protocol CustomAreaPrompt: AnyObject {

    func ask(_ draft: CustomAreaDraft) -> CustomAreaRequest?
}
