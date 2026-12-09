@MainActor
public protocol RecoveryStore: AnyObject {

    func load() -> RecoveryLoadResult
    func save(_ record: RecoveryRecord) throws
    func clear() throws
    /// Keeps an unreadable record for inspection (e.g. renamed to `.corrupt`) so the next `load()` returns `.none`.
    func moveCorruptAside() throws
}
