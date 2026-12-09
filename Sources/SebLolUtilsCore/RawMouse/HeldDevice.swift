/// One device whose acceleration we replaced with -1, with the value to give back.
public struct HeldDevice: Codable, Equatable, Sendable {

    public let registryID: UInt64
    public let key: String
    /// Invariant: never -1.
    public var original: Int32
    public var globalAtCapture: Int32?
    public let name: String
    public let vendorID: Int?
    public let productID: Int?

    public init(
        registryID: UInt64,
        key: String,
        original: Int32,
        globalAtCapture: Int32?,
        name: String,
        vendorID: Int? = nil,
        productID: Int? = nil,
    ) {
        self.registryID = registryID
        self.key = key
        self.original = original
        self.globalAtCapture = globalAtCapture
        self.name = name
        self.vendorID = vendorID
        self.productID = productID
    }
}

// MARK: - Public

public extension HeldDevice {

    var deviceID: PointerDeviceID {
        PointerDeviceID(registryID: registryID)
    }
}
