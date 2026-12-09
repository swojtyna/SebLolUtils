import Darwin

/// The private WindowServer calls behind Block System Shortcuts, resolved at runtime (ADR-019) so a macOS without them
/// hides the feature instead of crashing. Declarations from NUIKit/CGSInternal `CGSHotKeys.h`:
/// `bool CGSIsSymbolicHotKeyEnabled(CGSSymbolicHotKey)` and
/// `CGError CGSSetSymbolicHotKeyEnabled(CGSSymbolicHotKey, bool)`; `CGSSymbolicHotKey` is a C enum (32-bit int),
/// `CGError` an `int32_t`. AltTab ships the setter; the effect lasts until logout, not until this process ends.
public struct SymbolicHotKeyFunctions: Sendable {

    public typealias IsEnabled = @convention(c) (Int32) -> Bool
    public typealias SetEnabled = @convention(c) (Int32, Bool) -> Int32

    public let isEnabled: IsEnabled
    public let setEnabled: SetEnabled

    public init(isEnabled: IsEnabled, setEnabled: SetEnabled) {
        self.isEnabled = isEnabled
        self.setEnabled = setEnabled
    }

    // MARK: - Public

    /// Both symbols from the already loaded CoreGraphics/SkyLight images, or nil if either is missing.
    public static func resolve() -> Self? {
        // `RTLD_DEFAULT` (`(void *)-2` in <dlfcn.h>) is a C macro Swift does not import: search every loaded image.
        let everyImage = UnsafeMutableRawPointer(bitPattern: -2)
        guard
            let getter = dlsym(everyImage, "CGSIsSymbolicHotKeyEnabled"),
            let setter = dlsym(everyImage, "CGSSetSymbolicHotKeyEnabled")
        else {
            return nil
        }
        return Self(
            isEnabled: unsafeBitCast(getter, to: IsEnabled.self),
            setEnabled: unsafeBitCast(setter, to: SetEnabled.self),
        )
    }
}
