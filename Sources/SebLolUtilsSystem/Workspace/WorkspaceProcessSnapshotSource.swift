import AppKit
import Darwin
import SebLolUtilsCore

/// `ProcessSnapshotSource` from `NSWorkspace` (bundle ids of apps) and libproc (executable paths of this user's
/// processes, which also covers LaunchAgent binaries without a bundle). Read-only, no permission needed.
public final class WorkspaceProcessSnapshotSource: ProcessSnapshotSource {

    private let workspace: NSWorkspace

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
    }

    // MARK: - ProcessSnapshotSource

    public func snapshot() -> ProcessSnapshot {
        let apps = workspace.runningApplications.filter { !$0.isTerminated }
        return ProcessSnapshot(
            bundleIDs: Set(apps.compactMap(\.bundleIdentifier)),
            executablePaths: Set(apps.compactMap(\.executableURL?.path)).union(Self.userProcessPaths()),
        )
    }
}

// MARK: - Private

private extension WorkspaceProcessSnapshotSource {

    static func userProcessPaths() -> Set<String> {
        let capacity = 4096
        var pids = [pid_t](repeating: 0, count: capacity)
        let bytes = proc_listpids(UInt32(PROC_UID_ONLY), getuid(), &pids, Int32(capacity * MemoryLayout<pid_t>.size))
        guard bytes > 0 else { return [] }
        let count = min(Int(bytes) / MemoryLayout<pid_t>.size, capacity)
        return Set(pids.prefix(count).filter { $0 > 0 }.compactMap(path(of:)))
    }

    static func path(of pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return nil }
        return stringFromSysctlBytes(buffer)
    }
}
