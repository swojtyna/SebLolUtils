/// One feature's crash journal (`<directory>/<feature>-recovery.json` in production).
@MainActor
public protocol Journal<Record>: AnyObject {

    associatedtype Record: JournalRecord

    func load() -> JournalLoadResult<Record>
    func save(_ record: Record) throws
    func clear() throws
    /// Keeps an unreadable record for inspection (e.g. renamed to `.corrupt`) so the next `load()` returns `.none`.
    func moveCorruptAside() throws
}
