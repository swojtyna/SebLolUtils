import Foundation
import SebLolUtilsCore

/// `SettingsStore` over a `UserDefaults` domain. Missing keys mean the defaults: every feature off, launch at login
/// off, policy `.whileFrontmost`, welcome not seen.
public final class UserDefaultsSettingsStore: SettingsStore {

    // MARK: - Properties

    private let defaults: UserDefaults

    public var launchAtLogin: Bool {
        get { defaults.bool(forKey: Constants.launchAtLoginKey) }
        set { defaults.set(newValue, forKey: Constants.launchAtLoginKey) }
    }

    public var activationPolicy: ActivationPolicy {
        get {
            defaults.string(forKey: Constants.activationPolicyKey).flatMap(ActivationPolicy.init(rawValue:))
                ?? .whileFrontmost
        }
        set { defaults.set(newValue.rawValue, forKey: Constants.activationPolicyKey) }
    }

    public var hasSeenWelcome: Bool {
        get { defaults.bool(forKey: Constants.hasSeenWelcomeKey) }
        set { defaults.set(newValue, forKey: Constants.hasSeenWelcomeKey) }
    }

    // MARK: - Lifecycle

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// - Parameter suiteName: nil = the app's standard domain; tests pass a unique suite.
    public convenience init?(suiteName: String?) {
        guard let suiteName else {
            self.init(defaults: .standard)
            return
        }
        guard let defaults = UserDefaults(suiteName: suiteName) else { return nil }
        self.init(defaults: defaults)
    }

    // MARK: - SettingsStore

    public func isEnabled(_ feature: FeatureID) -> Bool {
        defaults.bool(forKey: Self.enabledKey(for: feature))
    }

    public func setEnabled(_ enabled: Bool, for feature: FeatureID) {
        defaults.set(enabled, forKey: Self.enabledKey(for: feature))
    }

    public func hasConfirmed(_ feature: FeatureID) -> Bool {
        defaults.bool(forKey: Self.confirmedKey(for: feature))
    }

    public func setConfirmed(_ feature: FeatureID) {
        defaults.set(true, forKey: Self.confirmedKey(for: feature))
    }
}

// MARK: - Private

private extension UserDefaultsSettingsStore {

    enum Constants {
        static let launchAtLoginKey = "launchAtLogin"
        static let activationPolicyKey = "activationPolicy"
        static let hasSeenWelcomeKey = "hasSeenWelcome"
    }

    static func enabledKey(for feature: FeatureID) -> String {
        "feature.\(feature.rawValue).enabled"
    }

    static func confirmedKey(for feature: FeatureID) -> String {
        "feature.\(feature.rawValue).confirmed"
    }
}
