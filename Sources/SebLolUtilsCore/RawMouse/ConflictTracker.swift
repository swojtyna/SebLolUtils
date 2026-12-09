import Foundation

/// Per-device conflict state (raw-mouse.md §2.6): counts our rewrites, remembers each entry as it was before the first
/// rewrite in the window, and marks the devices we stopped rewriting until the session resets.
public struct ConflictTracker: Equatable, Sendable {

    private var detector = RewriteConflictDetector()
    private var conflicted: Set<PointerDeviceID> = []
    private var entriesBeforeRewrites: [PointerDeviceID: HeldDevice] = [:]

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    public func isConflicted(_ id: PointerDeviceID) -> Bool {
        conflicted.contains(id)
    }

    /// The first held entry we stopped rewriting, for the status line.
    public func firstConflicted(in entries: [HeldDevice]) -> HeldDevice? {
        entries.first { conflicted.contains($0.deviceID) }
    }

    /// Call before adopting a changed value of `entry` and writing -1 again.
    public mutating func registerRewrite(of entry: HeldDevice, at now: Date) -> ConflictOutcome {
        let id = entry.deviceID
        switch detector.registerRewrite(of: id, at: now) {
        case .conflict:
            conflicted.insert(id)
            return .stop(revertTo: entriesBeforeRewrites[id])
        case .firstInWindow:
            entriesBeforeRewrites[id] = entry
        case .allowed:
            break
        }
        return .rewrite
    }

    public mutating func forget(_ id: PointerDeviceID) {
        conflicted.remove(id)
        entriesBeforeRewrites[id] = nil
        detector.forget(id)
    }

    public mutating func reset() {
        self = Self()
    }
}
