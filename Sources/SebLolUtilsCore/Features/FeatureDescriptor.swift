/// Static facts about a feature, one per feature.
public struct FeatureDescriptor: Equatable, Sendable {

    public let id: FeatureID
    /// Menu title. Never changes with state; the subtitle carries state.
    public let title: String
    /// The menu section it is listed in.
    public let group: FeatureGroup
    /// One line explaining the feature, shown while it is off and no game runs, when the feature's presentation has
    /// no subtitle of its own.
    public let offSubtitle: String?
    /// Granted by the user in System Settings; the host keeps the feature released until all are granted.
    public let permissions: Set<Permission>
    /// Asked once, before the feature is first turned on; nil = turns on at once.
    public let enableConfirmation: EnableConfirmation?

    public init(
        id: FeatureID,
        title: String,
        group: FeatureGroup = .mouse,
        offSubtitle: String? = nil,
        permissions: Set<Permission> = [],
        enableConfirmation: EnableConfirmation? = nil,
    ) {
        self.id = id
        self.title = title
        self.group = group
        self.offSubtitle = offSubtitle
        self.permissions = permissions
        self.enableConfirmation = enableConfirmation
    }
}
