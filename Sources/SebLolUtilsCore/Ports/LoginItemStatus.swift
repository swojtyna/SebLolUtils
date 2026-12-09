public enum LoginItemStatus: Equatable, Sendable {

    case notRegistered
    case enabled
    case requiresApproval
    /// Never registered by this copy (normal on first install and after an ad-hoc reinstall); `register()` works.
    case notFound
}
