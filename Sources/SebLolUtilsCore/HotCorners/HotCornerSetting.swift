/// What one corner does: the Dock's action code and modifier mask. nil = the key is absent (no action).
/// Action codes: 0 and 1 mean none; 2 Mission Control, 3 App windows, 4 Desktop, 5 screen saver, … 14 Quick Note.
/// Modifier: 0 none, 131072 ⇧, 262144 ⌃, 524288 ⌥, 1048576 ⌘.
public struct HotCornerSetting: Codable, Equatable, Sendable {

    /// What the feature writes to disable a corner.
    public static let disabled = Self(action: 0, modifier: 0)

    public let action: Int?
    public let modifier: Int?

    public init(action: Int?, modifier: Int?) {
        self.action = action
        self.modifier = modifier
    }

    // MARK: - Public

    /// The corner triggers something when the pointer reaches it.
    public var hasAction: Bool {
        guard let action else {
            return false
        }
        return action > 1
    }

    /// Still what the feature wrote: nobody has set a new action since.
    public var isDisabledByFeature: Bool {
        action == Self.disabled.action
    }
}
