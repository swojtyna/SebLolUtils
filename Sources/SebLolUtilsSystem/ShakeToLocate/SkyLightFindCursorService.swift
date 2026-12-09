import CoreFoundation
import Darwin
import SebLolUtilsCore

/// `FindCursorService` over private SkyLight symbols resolved with `dlsym` (ADR-019); unavailable when any is missing.
///
/// Evidence (macOS 26.7, disassembly + a same-process round trip): `SLSPackagesDisableFindCursor(cid, Bool)` writes
/// the global preference `CGDisableCursorLocationMagnification` (any app, current user, any host) as a CFBoolean,
/// synchronizes it, then pushes it to WindowServer with `SLSPackagesSetFindCursorPrefs`; it returns nothing useful,
/// so success is checked by reading the preference back. WindowServer applies the same preference at login.
public final class SkyLightFindCursorService: FindCursorService {

    // MARK: - Types

    private typealias MainConnectionID = @convention(c) () -> UInt32
    private typealias DisableFindCursor = @convention(c) (UInt32, Bool) -> Void

    // MARK: - Properties

    private let mainConnectionID: MainConnectionID?
    private let disableFindCursor: DisableFindCursor?
    private let key = "CGDisableCursorLocationMagnification" as CFString

    // MARK: - Lifecycle

    public init() {
        let handle = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)
        mainConnectionID = Self.resolve(["SLSMainConnectionID", "CGSMainConnectionID"], in: handle)
        disableFindCursor = Self.resolve(["SLSPackagesDisableFindCursor", "CGSPackagesDisableFindCursor"], in: handle)
    }

    // MARK: - FindCursorService

    public var isAvailable: Bool {
        mainConnectionID != nil && disableFindCursor != nil
    }

    public func preference() -> FindCursorPreference {
        CFPreferencesSynchronize(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        let value = CFPreferencesCopyValue(
            key,
            kCFPreferencesAnyApplication,
            kCFPreferencesCurrentUser,
            kCFPreferencesAnyHost,
        )
        return findCursorPreference(from: value)
    }

    public func setDisabled(_ disabled: Bool) {
        guard let mainConnectionID, let disableFindCursor else {
            return
        }
        disableFindCursor(mainConnectionID(), disabled)
    }

    public func enablePreference() {
        CFPreferencesSetValue(
            key,
            kCFBooleanFalse,
            kCFPreferencesAnyApplication,
            kCFPreferencesCurrentUser,
            kCFPreferencesAnyHost,
        )
        CFPreferencesSynchronize(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }

    public func removePreference() {
        CFPreferencesSetValue(key, nil, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        CFPreferencesSynchronize(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }
}

// MARK: - Private

private extension SkyLightFindCursorService {

    /// `RTLD_DEFAULT` from `<dlfcn.h>`, which Swift does not import.
    static let defaultSearch = UnsafeMutableRawPointer(bitPattern: -2)

    /// Each name in SkyLight first, then the default search (CoreGraphics re-exports the `CGS…` names).
    static func resolve<Function>(_ names: [String], in handle: UnsafeMutableRawPointer?) -> Function? {
        let handles = [handle, defaultSearch].compactMap(\.self)
        for name in names {
            for handle in handles {
                if let symbol = dlsym(handle, name) {
                    return unsafeBitCast(symbol, to: Function.self)
                }
            }
        }
        return nil
    }
}
