/// Decides from a HID service's property dictionary whether Raw Mouse manages it, and which key to write.
/// Pure so the System adapter passes raw properties and tests cover the rule (raw-mouse.md §1, F4, case 35).
/// Matches by usage only, never by vendor (rule 4).
public struct MouseServiceFilter {

    public static let primaryUsagePageKey = "PrimaryUsagePage"
    public static let primaryUsageKey = "PrimaryUsage"
    public static let usagePairsKey = "DeviceUsagePairs"
    public static let usagePageKey = "DeviceUsagePage"
    public static let usageKey = "DeviceUsage"
    public static let accelerationTypeKey = "HIDPointerAccelerationType"

    // MARK: - Public

    /// The acceleration key for a Generic Desktop / Mouse service whose acceleration type is the mouse key or
    /// missing; nil for trackpads, digitizers and anything else.
    public static func accelerationKey(for properties: [String: Any]) -> String? {
        guard conformsToMouse(properties) else {
            return nil
        }
        guard let type = properties[accelerationTypeKey] else {
            return PointerDevice.defaultAccelerationKey
        }
        return type as? String == PointerDevice.defaultAccelerationKey ? PointerDevice.defaultAccelerationKey : nil
    }
}

// MARK: - Private

private extension MouseServiceFilter {

    enum Constants {

        static let genericDesktopPage = 1
        static let mouseUsage = 2
    }

    static func conformsToMouse(_ properties: [String: Any]) -> Bool {
        if isMouse(page: properties[primaryUsagePageKey], usage: properties[primaryUsageKey]) {
            return true
        }
        let pairs = properties[usagePairsKey] as? [[String: Any]] ?? []
        return pairs.contains { isMouse(page: $0[usagePageKey], usage: $0[usageKey]) }
    }

    static func isMouse(page: Any?, usage: Any?) -> Bool {
        page as? Int == Constants.genericDesktopPage && usage as? Int == Constants.mouseUsage
    }
}
