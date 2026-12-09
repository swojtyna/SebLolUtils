@MainActor
public protocol SettingsStore: AnyObject {

    /// The user's wish; the real login item state comes from `LoginItemService.status`.
    var launchAtLogin: Bool { get set }
    var activationPolicy: ActivationPolicy { get set }

    func isEnabled(_ feature: FeatureID) -> Bool
    func setEnabled(_ enabled: Bool, for feature: FeatureID)
}
