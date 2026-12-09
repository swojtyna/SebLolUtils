public enum PermissionStatus: Equatable, Sendable {

    case granted
    /// Not granted yet, or turned off by the user.
    case denied
}
