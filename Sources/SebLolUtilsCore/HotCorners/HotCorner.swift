/// One screen corner of macOS Hot Corners. The raw value is the corner's part of the Dock preference keys
/// (`wvous-<rawValue>-corner`, `wvous-<rawValue>-modifier` in `com.apple.dock`).
public enum HotCorner: String, Codable, Sendable, CaseIterable {

    case topLeft = "tl"
    case topRight = "tr"
    case bottomLeft = "bl"
    case bottomRight = "br"
}
