import SebLolUtilsCore

/// Reads a HID service's properties through `copy` and normalizes them for `MouseServiceFilter`: integer keys become
/// `Int` (CF booleans, numeric strings and fractions are dropped), other keys are kept only as `String`.
/// Usage keys are cached in the client; detail keys are a round trip to the HID server (~0.05 ms each), so they are
/// read only for services with the mouse usage.
nonisolated func mouseServiceProperties(copy: (String) -> Any?) -> [String: Any] {
    var properties: [String: Any] = [:]
    for key in [MouseServiceFilter.primaryUsagePageKey, MouseServiceFilter.primaryUsageKey] {
        properties[key] = normalized(copy(key), integer: true)
    }
    guard MouseServiceFilter.hasMouseUsage(properties) else {
        return properties
    }
    for key in MouseServiceFilter.detailKeys {
        properties[key] = normalized(copy(key), integer: MouseServiceFilter.integerKeys.contains(key))
    }
    return properties
}

nonisolated private func normalized(_ raw: Any?, integer: Bool) -> Any? {
    integer ? intValue(raw) : raw as? String
}
