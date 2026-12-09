/// What the menu shows for one feature. `MenuModel` places it; nothing feature-specific is left in the menu code.
public struct FeaturePresentation: Equatable, Sendable {

    /// Under the toggle. nil = the descriptor's `offSubtitle` while off with no game, else nothing.
    public var subtitle: String?
    /// ⚠︎ rows worded as the fix (plus their Option alternates), shown between the status line and the features.
    public var warnings: [MenuItemModel]
    /// One-time gray line under the status line, e.g. what launch recovery restored.
    public var notice: String?
    /// Option-only item that replaces the toggle while Option is held.
    public var alternate: MenuItemModel?
    /// Rows placed right after the toggle (and its alternate), e.g. a submenu of the feature's options.
    public var options: [MenuItemModel]
    public var activity: FeatureActivity

    public init(
        subtitle: String? = nil,
        warnings: [MenuItemModel] = [],
        notice: String? = nil,
        alternate: MenuItemModel? = nil,
        options: [MenuItemModel] = [],
        activity: FeatureActivity = .idle,
    ) {
        self.subtitle = subtitle
        self.warnings = warnings
        self.notice = notice
        self.alternate = alternate
        self.options = options
        self.activity = activity
    }
}
