/// Menu bar glyph. Template only, never color (menu-ux.md §4).
public enum IconState: Equatable, Sendable {

    /// Outline: the app is not changing anything.
    case idle
    /// Filled: Raw Mouse is holding devices right now.
    case holding
    /// Outline with an exclamation badge: an error or a pending restore needs attention.
    case error
}
