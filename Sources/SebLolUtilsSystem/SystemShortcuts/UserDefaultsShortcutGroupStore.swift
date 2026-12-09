import Foundation
import SebLolUtilsCore

/// `ShortcutGroupStore` over the app's `UserDefaults`: `feature.systemShortcuts.group.<group>.blocked`; a missing key
/// means blocked (every group on by default, ADR-020).
public final class UserDefaultsShortcutGroupStore: ShortcutGroupStore {

    private let defaults: UserDefaults

    // MARK: - Lifecycle

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    // MARK: - ShortcutGroupStore

    public func isBlocked(_ group: ShortcutGroup) -> Bool {
        defaults.object(forKey: Self.key(for: group)) as? Bool ?? true
    }

    public func setBlocked(_ blocked: Bool, for group: ShortcutGroup) {
        defaults.set(blocked, forKey: Self.key(for: group))
    }
}

// MARK: - Private

private extension UserDefaultsShortcutGroupStore {

    static func key(for group: ShortcutGroup) -> String {
        "feature.\(FeatureID.systemShortcuts.rawValue).group.\(group.rawValue).blocked"
    }
}
