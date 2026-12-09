/// `HIDMouseAcceleration` from the `HIDParameters` dictionary of the `IOHIDSystem` registry entry.
nonisolated func accelerationFromHIDParameters(_ parameters: Any?) -> Int32? {
    guard let dictionary = parameters as? [String: Any] else { return nil }
    return accelerationValue(dictionary["HIDMouseAcceleration"])
}
