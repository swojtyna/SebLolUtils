import SebLolUtilsCore

final class InMemorySettingsStore: SettingsStore {

    var launchAtLogin = false
    var activationPolicy: ActivationPolicy = .whileFrontmost
    private var enabled: Set<FeatureID> = []

    func isEnabled(_ feature: FeatureID) -> Bool {
        enabled.contains(feature)
    }

    func setEnabled(_ isOn: Bool, for feature: FeatureID) {
        if isOn {
            enabled.insert(feature)
        } else {
            enabled.remove(feature)
        }
    }
}
