import Foundation

/// Single-instance rule: two copies (e.g. one in Downloads, one in Applications) would both hold devices and fight
/// over the recovery files, so a copy quits at launch when an older one runs. The oldest copy keeps running.
/// Order: launch date (unknown counts as oldest), then pid, so exactly one of any set of copies survives.
public enum DuplicateLaunch {

    /// - Parameter running: every copy with this app's bundle id, this process included or not.
    public static func shouldQuit(me: AppInstance, running: [AppInstance]) -> Bool {
        running.contains { other in
            other.pid != me.pid && !other.isTerminated && isOlder(other, than: me)
        }
    }
}

// MARK: - Private

private extension DuplicateLaunch {

    static func isOlder(_ lhs: AppInstance, than rhs: AppInstance) -> Bool {
        let lhsDate = lhs.launchDate ?? .distantPast
        let rhsDate = rhs.launchDate ?? .distantPast
        return lhsDate == rhsDate ? lhs.pid < rhs.pid : lhsDate < rhsDate
    }
}
