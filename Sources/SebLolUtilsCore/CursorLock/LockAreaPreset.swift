/// The lock area choices in the menu's submenu. `id` travels in `FeatureCommand.toggleOption(_:)`.
public enum LockAreaPreset: Equatable, Sendable {

    case gameWindow
    case wholeDisplay
    case size(width: Double, height: Double)
    /// Opens the "Custom…" dialog.
    case custom

    /// Common game resolutions, in points, centered on the game's display.
    public static let sizes: [Self] = [
        .size(width: 1280, height: 720),
        .size(width: 1600, height: 900),
        .size(width: 1920, height: 1080),
        .size(width: 2560, height: 1440),
    ]

    // MARK: - Lifecycle

    public init?(id: String) {
        switch id {
        case Self.gameWindow.id:
            self = .gameWindow
        case Self.wholeDisplay.id:
            self = .wholeDisplay
        case Self.custom.id:
            self = .custom
        default:
            guard let size = Self.sizes.first(where: { $0.id == id }) else {
                return nil
            }
            self = size
        }
    }

    // MARK: - Public

    public var id: String {
        switch self {
        case .gameWindow:
            "gameWindow"
        case .wholeDisplay:
            "wholeDisplay"
        case let .size(width, height):
            "\(Int(width))x\(Int(height))"
        case .custom:
            "custom"
        }
    }

    /// The setting this preset stands for; nil for `.custom` (needs the dialog).
    public var setting: LockAreaSetting? {
        switch self {
        case .gameWindow:
            .gameWindow
        case .wholeDisplay:
            LockAreaSetting(kind: .wholeDisplay)
        case let .size(width, height):
            LockAreaSetting(kind: .size(width: width, height: height, anchor: .centered))
        case .custom:
            nil
        }
    }

    /// The preset a stored setting matches; `.custom` for anything made with the dialog.
    public static func matching(_ setting: LockAreaSetting) -> Self {
        ([.gameWindow, .wholeDisplay] + sizes).first { $0.setting == setting } ?? .custom
    }
}
