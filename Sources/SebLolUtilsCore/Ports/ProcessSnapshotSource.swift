/// Reads what is running right now, for diagnostic hints only.
@MainActor
public protocol ProcessSnapshotSource: AnyObject {

    func snapshot() -> ProcessSnapshot
}
