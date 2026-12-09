import Foundation

/// Counts our rewrites of each device in a sliding window (raw-mouse.md §2.6): more than `maxRewrites` in
/// `window` seconds means another tool keeps writing the same property.
public struct RewriteConflictDetector: Equatable, Sendable {

    public static let maxRewrites = 3
    public static let window: TimeInterval = 60

    private var rewrites: [PointerDeviceID: [Date]] = [:]

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    /// Records the rewrite unless it would be one too many.
    public mutating func registerRewrite(of id: PointerDeviceID, at now: Date) -> RewriteVerdict {
        let recent = (rewrites[id] ?? []).filter { now.timeIntervalSince($0) < Self.window }
        guard recent.count < Self.maxRewrites else {
            rewrites[id] = recent
            return .conflict
        }
        rewrites[id] = recent + [now]
        return recent.isEmpty ? .firstInWindow : .allowed
    }

    public mutating func forget(_ id: PointerDeviceID) {
        rewrites[id] = nil
    }

    public mutating func reset() {
        rewrites.removeAll()
    }
}
