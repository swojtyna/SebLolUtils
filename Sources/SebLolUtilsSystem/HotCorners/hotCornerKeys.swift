import SebLolUtilsCore

/// The `com.apple.dock` preference keys of one corner: `wvous-<corner>-corner` (action) and `wvous-<corner>-modifier`.
nonisolated func hotCornerKeys(_ corner: HotCorner) -> (action: String, modifier: String) {
    ("wvous-\(corner.rawValue)-corner", "wvous-\(corner.rawValue)-modifier")
}
