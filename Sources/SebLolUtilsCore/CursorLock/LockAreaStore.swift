/// Persists the lock area choice. A missing or unreadable value loads as `.gameWindow`.
@MainActor
public protocol LockAreaStore: AnyObject {

    func load() -> LockAreaSetting
    func save(_ setting: LockAreaSetting)
    /// ADR-023 edge inset option; off when never set.
    var isEdgeInsetOn: Bool { get set }
}
