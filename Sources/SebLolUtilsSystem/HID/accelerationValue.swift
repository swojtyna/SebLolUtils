/// An HID acceleration property (16.16 fixed point, -1 = no acceleration) as Int32, or nil when it is missing,
/// not a number or out of range.
nonisolated func accelerationValue(_ value: Any?) -> Int32? {
    intValue(value).flatMap { Int32(exactly: $0) }
}
