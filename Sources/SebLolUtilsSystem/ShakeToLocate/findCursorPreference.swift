import CoreFoundation
import Foundation
import SebLolUtilsCore

/// Maps the raw `CGDisableCursorLocationMagnification` value the way SkyLight reads it: only a CFBoolean counts
/// (`SLSPackagesFindCursorIsDisabled` checks the type), anything else is left alone.
nonisolated func findCursorPreference(from value: CFPropertyList?) -> FindCursorPreference {
    guard let value else {
        return .absent
    }
    guard CFGetTypeID(value) == CFBooleanGetTypeID(), let flag = value as? NSNumber else {
        return .unrecognized
    }
    return flag.boolValue ? .disabled : .enabled
}
