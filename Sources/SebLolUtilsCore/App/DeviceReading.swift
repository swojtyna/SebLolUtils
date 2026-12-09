/// A managed mouse and its acceleration as read right now (nil = unreadable). For diagnostics only.
public struct DeviceReading: Equatable, Sendable {

    public let device: PointerDevice
    public let acceleration: Int32?

    public init(device: PointerDevice, acceleration: Int32?) {
        self.device = device
        self.acceleration = acceleration
    }
}
