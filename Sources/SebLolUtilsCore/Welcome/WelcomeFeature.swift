/// One feature line of the welcome window.
public struct WelcomeFeature: Equatable, Sendable {

    /// The feature's menu title.
    public let title: String
    /// What it does, one short sentence.
    public let summary: String
    /// The macOS permission it asks for when turned on, or "No permission".
    public let permission: String
    public let isExperimental: Bool

    public init(title: String, summary: String, permission: String, isExperimental: Bool) {
        self.title = title
        self.summary = summary
        self.permission = permission
        self.isExperimental = isExperimental
    }
}
