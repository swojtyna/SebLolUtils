import SebLolUtilsCore

/// In-memory Shake to Locate setting that behaves like SkyLight: `setDisabled` writes the preference as a Bool,
/// `removePreference` deletes it, `enablePreference` writes `false` (public route). Records the calls and, per call, whether the journal held a record at that moment.
final class FakeFindCursorService: FindCursorService {

    enum Call: Equatable {

        case setDisabled(Bool)
        case removePreference
        case enablePreference
    }

    var isAvailable: Bool
    var stored: FindCursorPreference
    /// The call has no effect (as if WindowServer ignored it).
    var ignoresWrites = false
    /// Asked at each write; the test wires it to the journal to check write-ahead ordering.
    var journalHasRecord: () -> Bool = { false }
    private(set) var calls: [Call] = []
    private(set) var journaledAtWrite: [Bool] = []

    init(stored: FindCursorPreference = .enabled, isAvailable: Bool = true) {
        self.stored = stored
        self.isAvailable = isAvailable
    }

    func preference() -> FindCursorPreference {
        stored
    }

    func setDisabled(_ disabled: Bool) {
        calls.append(.setDisabled(disabled))
        journaledAtWrite.append(journalHasRecord())
        if !ignoresWrites {
            stored = disabled ? .disabled : .enabled
        }
    }

    func enablePreference() {
        calls.append(.enablePreference)
        if !ignoresWrites {
            stored = .enabled
        }
    }

    func removePreference() {
        calls.append(.removePreference)
        if !ignoresWrites {
            stored = .absent
        }
    }
}
