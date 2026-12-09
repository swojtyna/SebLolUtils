/// A mouse-type pointer service. Name and vendor/product IDs are for display only, never for matching.
public struct PointerDevice: Equatable, Sendable {

    public static let defaultAccelerationKey = "HIDMouseAcceleration"
    /// Negative acceleration skips the accelerator entirely: raw 1:1 deltas (raw-mouse.md F3).
    public static let rawAcceleration: Int32 = -1

    public let id: PointerDeviceID
    /// From `HIDPointerAccelerationType`.
    public let accelerationKey: String
    public let name: String
    public let vendorID: Int?
    public let productID: Int?

    public init(
        id: PointerDeviceID,
        accelerationKey: String = Self.defaultAccelerationKey,
        name: String,
        vendorID: Int? = nil,
        productID: Int? = nil,
    ) {
        self.id = id
        self.accelerationKey = accelerationKey
        self.name = name
        self.vendorID = vendorID
        self.productID = productID
    }
}
