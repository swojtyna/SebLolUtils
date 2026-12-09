import SebLolUtilsCore

/// In-memory WindowServer hot keys: `runtime` (missing = enabled), the user's `saved` setting (missing = enabled),
/// hot keys whose set call fails, and every set call in order.
final class FakeSymbolicHotKeyService: SymbolicHotKeyService {

    struct SetCall: Equatable {

        let hotKey: Int
        let enabled: Bool
    }

    var runtime: [Int: Bool] = [:]
    var saved: [Int: Bool] = [:]
    var failing: Set<Int> = []
    private(set) var setCalls: [SetCall] = []

    var disabledHotKeys: Set<Int> {
        Set(runtime.filter { !$0.value }.keys)
    }

    func isEnabled(_ hotKey: Int) -> Bool {
        runtime[hotKey] ?? true
    }

    func setEnabled(_ enabled: Bool, hotKey: Int) throws {
        setCalls.append(SetCall(hotKey: hotKey, enabled: enabled))
        guard !failing.contains(hotKey) else {
            throw FakeError.saveFailed
        }
        runtime[hotKey] = enabled
    }

    func savedEnabled(_ hotKey: Int) -> Bool {
        saved[hotKey] ?? true
    }
}
