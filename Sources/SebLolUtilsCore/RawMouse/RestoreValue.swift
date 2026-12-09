/// The value to write back to a held device (raw-mouse.md §2.4), or nil when no safe value exists.
/// A device that followed the system value gets the current system value, so a slider move during the match is kept.
/// A per-device value someone set on purpose (e.g. LinearMouse) is given back as it was.
public func restoreValue(for entry: HeldDevice, system: Int32?) -> Int32? {
    let usableSystem = system.flatMap { $0 == PointerDevice.rawAcceleration ? nil : $0 }
    guard entry.original != PointerDevice.rawAcceleration else {
        return usableSystem
    }
    guard entry.original == entry.globalAtCapture, let usableSystem else {
        return entry.original
    }
    return usableSystem
}
