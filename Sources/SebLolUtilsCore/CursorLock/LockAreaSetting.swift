/// The user's lock area choice, persisted. Presets follow the game's display and any display layout; an area made
/// with "Custom…" remembers the layout it was made for and falls back to the game window when the layout changes.
public struct LockAreaSetting: Codable, Equatable, Sendable {

    public static let gameWindow = Self(kind: .gameWindow)

    public var kind: LockAreaKind
    /// nil = the display the game window is on.
    public var displayID: String?
    /// `DisplayLayout.fingerprint` when the area was made for one layout; nil = valid for every layout.
    public var layout: String?

    public init(kind: LockAreaKind, displayID: String? = nil, layout: String? = nil) {
        self.kind = kind
        self.displayID = displayID
        self.layout = layout
    }

    // MARK: - Public

    /// A stored size that is not a finite number of at least `LockGeometry.minimumSide` points falls back to the
    /// game window (hand-edited or corrupt settings).
    public var sanitized: Self {
        guard case let .size(width, height, anchor) = kind else {
            return self
        }
        let numbers = [width, height] + anchor.numbers
        guard numbers.allSatisfy(\.isFinite), min(width, height) >= LockGeometry.minimumSide else {
            return .gameWindow
        }
        return self
    }

    /// True when made for another display layout than `displays`; an empty list (mid-reconfiguration) is unknown.
    public func isStale(for displays: [LockDisplay]) -> Bool {
        guard let layout, !displays.isEmpty else {
            return false
        }
        return layout != DisplayLayout.fingerprint(displays)
    }
}

// MARK: - Private

private extension LockAnchor {

    var numbers: [Double] {
        switch self {
        case .centered:
            []
        case let .offset(x, y):
            [x, y]
        }
    }
}
