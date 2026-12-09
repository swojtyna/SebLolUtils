/// A user-facing feature toggle. Every feature is off by default. Settings key: `feature.<rawValue>.enabled`.
/// A case shows up in the menu only once its feature is registered with the `FeatureHost`.
public enum FeatureID: String, Codable, Sendable, CaseIterable {

    case rawMouse
    case cursorLock
    case cursorRestore
    case hotCorners
    case shakeToLocate
    case systemShortcuts
}
