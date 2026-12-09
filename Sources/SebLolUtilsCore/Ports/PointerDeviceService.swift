@MainActor
public protocol PointerDeviceService: AnyObject {

    var onEvent: ((PointerDeviceEvent) -> Void)? { get set }

    /// Mouse-type services only (GD/Mouse, mouse acceleration type).
    func currentDevices() -> [PointerDevice]
    /// nil = unreadable (service gone, HID down, not a number).
    func acceleration(of id: PointerDeviceID) -> Int32?
    /// true only if the write landed.
    func setAcceleration(_ value: Int32, of id: PointerDeviceID) -> Bool
    /// The user's system-wide value.
    func systemAcceleration() -> Int32?
}
