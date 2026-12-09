import SebLolUtilsCore

/// Calls of several `FakeFeature`s in one list, to check ordering across features.
final class FakeFeatureLog {

    private(set) var entries: [String] = []

    func append(_ id: FeatureID, _ call: FakeFeature.Call) {
        let name = switch call {
        case .launch:
            "launch"
        case .reconcile:
            "reconcile"
        case .perform(let command):
            "perform \(command)"
        case .shutdown:
            "shutdown"
        }
        entries.append("\(id.rawValue) \(name)")
    }
}
