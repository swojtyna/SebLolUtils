import CoreFoundation
import Foundation

/// A CF/NSNumber property value that is a real number (CFBoolean excluded), or nil.
nonisolated func numericValue(_ value: Any?) -> NSNumber? {
    guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() else { return nil }
    return number
}
