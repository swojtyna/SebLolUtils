import SebLolUtilsCore

final class FakeSettingsStore: SettingsStore {

    var launchAtLogin = false
    var activationPolicy: ActivationPolicy = .whileFrontmost
    var hasSeenWelcome = false
    private var enabled: Set<FeatureID> = []
    private var confirmed: Set<FeatureID> = []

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

    func hasConfirmed(_ feature: FeatureID) -> Bool {
        confirmed.contains(feature)
    }

    func setConfirmed(_ feature: FeatureID) {
        confirmed.insert(feature)
    }
}
