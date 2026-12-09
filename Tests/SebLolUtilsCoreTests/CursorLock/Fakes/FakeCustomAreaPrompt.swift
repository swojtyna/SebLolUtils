import SebLolUtilsCore

/// "Custom…" dialog that answers with a scripted request and records the draft it was shown.
final class FakeCustomAreaPrompt: CustomAreaPrompt {

    var answer: CustomAreaRequest?
    private(set) var drafts: [CustomAreaDraft] = []

    func ask(_ draft: CustomAreaDraft) -> CustomAreaRequest? {
        drafts.append(draft)
        return answer
    }
}
