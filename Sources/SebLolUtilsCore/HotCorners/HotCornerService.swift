/// The Dock's Hot Corners preferences (`com.apple.dock`). Writes land in the preferences only; the Dock reads them
/// when it starts (`DockRestarter`).
@MainActor
public protocol HotCornerService: AnyObject {

    /// The current setting of every corner.
    func settings() -> [HotCorner: HotCornerSetting]
    /// A configuration profile (MDM) forces a corner key, so a write would not stick.
    func isManaged() -> Bool
    /// Writes the given corners (a nil value deletes its key) and synchronizes once.
    func write(_ settings: [HotCorner: HotCornerSetting]) throws
}
