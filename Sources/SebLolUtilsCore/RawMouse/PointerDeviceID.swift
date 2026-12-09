/// Identity of one HID pointer service for the lifetime of that service (IORegistry entry ID).
public struct PointerDeviceID: Hashable, Codable, Sendable {

    public let registryID: UInt64

    public init(registryID: UInt64) {
        self.registryID = registryID
    }
}
