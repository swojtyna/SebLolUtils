import Foundation

/// An integer property value from IOKit/CF, or nil when it is missing or not an integral number.
nonisolated func intValue(_ value: Any?) -> Int? {
    guard let double = numericValue(value)?.doubleValue,
          double.rounded() == double,
          abs(double) < 9.0e18
    else { return nil }
    return Int(double)
}
