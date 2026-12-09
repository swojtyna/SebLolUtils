/// When the app relaunches itself after a grant, and how a relaunched copy knows it already tried
/// (.ai/research/permissions.md: macOS applies a grant only to a fresh launch; Karabiner-Elements and LinearMouse
/// relaunch on their own too). The relaunch carries the permissions it was for as launch arguments; a copy started that
/// way never relaunches for them again, so a grant that a fresh launch still can't use cannot loop. The menu then
/// offers the relaunch row instead.
public enum PermissionRelaunch {

    /// The launch argument that precedes the comma-separated permission names.
    public static let flag = "--relaunched-for-permissions"

    /// Launch arguments for a relaunch made for `permissions`.
    public static func arguments(for permissions: Set<Permission>) -> [String] {
        let names = Permission.allCases.filter(permissions.contains).map(\.rawValue)
        return names.isEmpty ? [] : [flag, names.joined(separator: ",")]
    }

    /// The permissions an earlier copy relaunched for, read from this process's launch arguments.
    public static func permissions(in arguments: [String]) -> Set<Permission> {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else {
            return []
        }
        return Set(arguments[index + 1].split(separator: ",").compactMap { Permission(rawValue: String($0)) })
    }

    /// The permissions to relaunch for now, including the ones tried before, or nil when a relaunch would not help:
    /// no enabled feature waits only for grants that need a relaunch, or every such grant was relaunched for already.
    public static func permissions(toRelaunchFor rows: [FeatureRowState], after tried: Set<Permission>)
        -> Set<Permission>? {
        let pending = Set(rows.filter(\.isWaitingForRelaunch).flatMap(\.relaunchPermissions))
        guard !pending.isEmpty, !pending.isSubset(of: tried) else {
            return nil
        }
        return pending.union(tried)
    }
}
