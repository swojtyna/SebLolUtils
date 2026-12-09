import Foundation
import SebLolUtilsCore

/// `LockAreaStore` over the app's `UserDefaults`: the setting as JSON under `feature.cursorLock.area`, the edge inset
/// option under `feature.cursorLock.edgeInset`. Missing or unreadable data loads as the game window.
public final class UserDefaultsLockAreaStore: LockAreaStore {

    public static let areaKey = "feature.\(FeatureID.cursorLock.rawValue).area"
    public static let edgeInsetKey = "feature.\(FeatureID.cursorLock.rawValue).edgeInset"

    private let defaults: UserDefaults

    // MARK: - Lifecycle

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    // MARK: - LockAreaStore

    public var isEdgeInsetOn: Bool {
        get { defaults.bool(forKey: Self.edgeInsetKey) }
        set { defaults.set(newValue, forKey: Self.edgeInsetKey) }
    }

    public func load() -> LockAreaSetting {
        guard let data = defaults.data(forKey: Self.areaKey),
              let setting = try? JSONDecoder().decode(LockAreaSetting.self, from: data)
        else {
            return .gameWindow
        }
        return setting
    }

    public func save(_ setting: LockAreaSetting) {
        if let data = try? JSONEncoder().encode(setting) {
            defaults.set(data, forKey: Self.areaKey)
        }
    }
}
