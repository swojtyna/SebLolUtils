public enum PointerDeviceEvent: Equatable, Sendable {

    case added(PointerDevice)
    case removed(PointerDeviceID)
    /// Optional property callback; the controller re-reads values on any event anyway.
    case accelerationChanged
}
