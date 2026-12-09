/// Where a feature sits in the menu: one titled section per group, in `allCases` order (R2 F3b).
public enum FeatureGroup: String, Sendable, CaseIterable {

    /// Pointer behaviour in the match: Raw Mouse, Cursor Lock.
    case mouse
    /// macOS features that pop up mid-game: Hot Corners, Shake to Locate, system shortcuts.
    case stopInterrupting
    /// Riskier options, last in the menu: Restore League Cursor.
    case experimental

    // MARK: - Public

    /// The section header.
    public var title: String {
        switch self {
        case .mouse:
            "Mouse"
        case .stopInterrupting:
            "Stop macOS interrupting"
        case .experimental:
            "Experimental"
        }
    }
}
