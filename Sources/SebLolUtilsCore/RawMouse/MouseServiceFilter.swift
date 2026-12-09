/// Decides from a HID service's property dictionary whether Raw Mouse manages it, and describes it.
/// Pure so the System adapter passes normalized properties (numbers as `Int`, strings as `String`, CF booleans
/// dropped) and tests cover the rule (raw-mouse.md §1, F4, case 35).
///
/// Rules: primary usage Generic Desktop / Mouse (1/2) only, so the keyboard and headset services of the same physical
/// device are skipped; only services whose `HIDPointerAccelerationType` is `HIDMouseAcceleration`, missing or empty
/// are accepted (trackpads, digitizers and unknown types are left alone). Nothing is matched by vendor (rule 4).
public struct MouseServiceFilter {

    public static let primaryUsagePageKey = "PrimaryUsagePage"
    public static let primaryUsageKey = "PrimaryUsage"
    public static let accelerationTypeKey = "HIDPointerAccelerationType"
    public static let productKey = "Product"
    public static let vendorIDKey = "VendorID"
    public static let productIDKey = "ProductID"
    /// Keys the adapter reads only for services that pass the usage check.
    public static let detailKeys = [accelerationTypeKey, productKey, vendorIDKey, productIDKey]
    public static let integerKeys: Set<String> = [primaryUsagePageKey, primaryUsageKey, vendorIDKey, productIDKey]

    // MARK: - Public

    /// True for a Generic Desktop / Mouse primary usage; the adapter reads `detailKeys` only then.
    public static func hasMouseUsage(_ properties: [String: Any]) -> Bool {
        properties[primaryUsagePageKey] as? Int == Constants.genericDesktopPage
            && properties[primaryUsageKey] as? Int == Constants.mouseUsage
    }

    /// The acceleration key for a mouse service, nil for anything Raw Mouse must not touch.
    public static func accelerationKey(for properties: [String: Any]) -> String? {
        guard hasMouseUsage(properties) else {
            return nil
        }
        let type = nonEmptyString(properties[accelerationTypeKey]) ?? PointerDevice.defaultAccelerationKey
        return type == PointerDevice.defaultAccelerationKey ? type : nil
    }

    /// The device Raw Mouse manages for this service, or nil. Name and IDs are for display only.
    public static func device(registryID: UInt64, properties: [String: Any]) -> PointerDevice? {
        guard let key = accelerationKey(for: properties) else {
            return nil
        }
        return PointerDevice(
            id: PointerDeviceID(registryID: registryID),
            accelerationKey: key,
            name: nonEmptyString(properties[productKey]) ?? Constants.genericName,
            vendorID: properties[vendorIDKey] as? Int,
            productID: properties[productIDKey] as? Int,
        )
    }
}

// MARK: - Private

private extension MouseServiceFilter {

    enum Constants {

        static let genericDesktopPage = 1
        static let mouseUsage = 2
        static let genericName = "Mouse"
    }

    static func nonEmptyString(_ value: Any?) -> String? {
        guard let text = value as? String, !text.isEmpty else {
            return nil
        }
        return text
    }
}
