import CoreFoundation
import Foundation
import SebLolUtilsCore

/// `HotCornerService` over CFPreferences for `com.apple.dock` (current user, any host), what System Settings and
/// `defaults` write. Re-reads from cfprefsd before every read, so changes made in System Settings are seen.
public final class CFPreferencesHotCornerService: HotCornerService {

    private let domain: CFString

    // MARK: - Lifecycle

    /// - Parameter domain: the Dock's preferences domain; tests never use the real one.
    public init(domain: String = "com.apple.dock") {
        self.domain = domain as CFString
    }

    // MARK: - HotCornerService

    public func settings() -> [HotCorner: HotCornerSetting] {
        CFPreferencesAppSynchronize(domain)
        var result: [HotCorner: HotCornerSetting] = [:]
        for corner in HotCorner.allCases {
            let keys = hotCornerKeys(corner)
            let setting = hotCornerSetting(action: value(keys.action), modifier: value(keys.modifier))
            if setting.action != nil || setting.modifier != nil {
                result[corner] = setting
            }
        }
        return result
    }

    public func isManaged() -> Bool {
        HotCorner.allCases.contains { corner in
            let keys = hotCornerKeys(corner)
            return CFPreferencesAppValueIsForced(keys.action as CFString, domain)
                || CFPreferencesAppValueIsForced(keys.modifier as CFString, domain)
        }
    }

    public func write(_ settings: [HotCorner: HotCornerSetting]) throws {
        for (corner, setting) in settings {
            let keys = hotCornerKeys(corner)
            set(setting.action, keys.action)
            set(setting.modifier, keys.modifier)
        }
        guard CFPreferencesAppSynchronize(domain) else {
            throw HotCornerWriteError()
        }
    }
}

// MARK: - Private

private extension CFPreferencesHotCornerService {

    func value(_ key: String) -> Any? {
        CFPreferencesCopyAppValue(key as CFString, domain)
    }

    func set(_ number: Int?, _ key: String) {
        CFPreferencesSetAppValue(key as CFString, number.map { NSNumber(value: $0) }, domain)
    }
}
