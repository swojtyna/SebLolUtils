import Foundation

/// How often a feature may put its change back after something else undid it: at most `maxReapplies` per key in a
/// sliding `window`; one more means another writer keeps changing the same setting, so the feature stops and warns
/// (match-profile.md §4 C7, the same budget as Raw Mouse's rewrite conflict detector).
public struct ReapplyLimiter<Key: Hashable & Sendable>: Equatable, Sendable {

    public static var maxReapplies: Int {
        3
    }

    public static var window: TimeInterval {
        60
    }

    private var reapplies: [Key: [Date]] = [:]

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    /// Records the re-apply and returns true, unless it would be one too many in the window.
    public mutating func allow(_ key: Key, at now: Date) -> Bool {
        let recent = (reapplies[key] ?? []).filter { now.timeIntervalSince($0) < Self.window }
        guard recent.count < Self.maxReapplies else {
            reapplies[key] = recent
            return false
        }
        reapplies[key] = recent + [now]
        return true
    }

    public mutating func reset() {
        reapplies.removeAll()
    }
}
