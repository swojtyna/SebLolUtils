import Foundation

/// `com.apple.mouse.scaling` (a Double, e.g. 1.5) as the HID 16.16 fixed-point value (98304). Negative scaling means
/// "acceleration off" and is passed through as the same negative fixed-point value, which the HID stack treats as raw.
nonisolated func accelerationFromScaling(_ value: Any?) -> Int32? {
    guard let scaling = numericValue(value)?.doubleValue else { return nil }
    let scaled = (scaling * 65536).rounded()
    guard scaled.isFinite else { return nil }
    return Int32(exactly: scaled)
}
