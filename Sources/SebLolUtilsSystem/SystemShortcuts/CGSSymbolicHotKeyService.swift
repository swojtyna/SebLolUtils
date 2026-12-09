import CoreFoundation
import SebLolUtilsCore

/// `SymbolicHotKeyService` over the private `CGSIsSymbolicHotKeyEnabled` / `CGSSetSymbolicHotKeyEnabled` and a
/// read-only look at `com.apple.symbolichotkeys` for the user's saved settings. Never writes preferences.
public final class CGSSymbolicHotKeyService: SymbolicHotKeyService {

    // MARK: - Properties

    private let functions: SymbolicHotKeyFunctions
    private let readSavedHotKeys: () -> Any?

    // MARK: - Lifecycle

    /// - Parameter readSavedHotKeys: the `AppleSymbolicHotKeys` dictionary; tests pass a literal.
    public init(
        functions: SymbolicHotKeyFunctions,
        readSavedHotKeys: @escaping () -> Any? = CGSSymbolicHotKeyService.readPreferences,
    ) {
        self.functions = functions
        self.readSavedHotKeys = readSavedHotKeys
    }

    // MARK: - Public

    /// Fresh read of the user's saved hot keys (synchronized first, so a change made in System Settings is seen).
    nonisolated public static func readPreferences() -> Any? {
        let domain = "com.apple.symbolichotkeys" as CFString
        CFPreferencesAppSynchronize(domain)
        return CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString, domain)
    }

    // MARK: - SymbolicHotKeyService

    public func isEnabled(_ hotKey: Int) -> Bool {
        functions.isEnabled(Int32(hotKey))
    }

    public func setEnabled(_ enabled: Bool, hotKey: Int) throws {
        let code = functions.setEnabled(Int32(hotKey), enabled)
        guard code == 0 else {
            throw SymbolicHotKeyError(hotKey: hotKey, code: code)
        }
    }

    public func savedEnabled(_ hotKey: Int) -> Bool {
        savedHotKeyEnabled(hotKey, in: readSavedHotKeys())
    }
}
