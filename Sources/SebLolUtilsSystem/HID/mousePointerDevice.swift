import SebLolUtilsCore

/// Decides from a snapshot of one HID service's properties whether it is a mouse we may touch, and describes it.
///
/// Rules: primary usage GenericDesktop/Mouse (1/2) only, so the keyboard and headset services of the same physical
/// device are skipped; only services whose `HIDPointerAccelerationType` is `HIDMouseAcceleration` or missing are
/// accepted (trackpads, digitizers and unknown types are left alone). Nothing is matched by vendor.
nonisolated func mousePointerDevice(registryID: UInt64, properties: [String: Any]) -> PointerDevice? {
    guard
        intValue(properties["PrimaryUsagePage"]) == 1,
        intValue(properties["PrimaryUsage"]) == 2
    else { return nil }

    let key = (properties["HIDPointerAccelerationType"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        ?? PointerDevice.defaultAccelerationKey
    guard key == PointerDevice.defaultAccelerationKey else { return nil }

    let product = (properties["Product"] as? String).flatMap { $0.isEmpty ? nil : $0 }
    return PointerDevice(
        id: PointerDeviceID(registryID: registryID),
        accelerationKey: key,
        name: product ?? "Mouse",
        vendorID: intValue(properties["VendorID"]),
        productID: intValue(properties["ProductID"]),
    )
}
