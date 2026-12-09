/// What a feature contributes to the menu bar icon: any `.attention` badges it, else any `.active` fills it.
public enum FeatureActivity: Equatable, Sendable {

    /// Not changing anything.
    case idle
    /// Changing the system right now.
    case active
    /// A failure or a pending restore the user should see.
    case attention
}
