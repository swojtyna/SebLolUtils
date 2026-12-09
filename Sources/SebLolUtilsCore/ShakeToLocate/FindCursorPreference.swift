/// The user's "Shake mouse pointer to locate" setting as stored in the global preference
/// `CGDisableCursorLocationMagnification` (which the SkyLight call writes and WindowServer reads at login).
public enum FindCursorPreference: String, Codable, Equatable, Sendable {

    /// No value: Apple's default, shake enabled.
    case absent
    /// `false`: shake enabled.
    case enabled
    /// `true`: shake disabled.
    case disabled
    /// A value of another type. Left alone: we cannot tell what WindowServer makes of it.
    case unrecognized
}
