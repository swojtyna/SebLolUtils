/// Launch recovery (raw-mouse.md §3.3): reads the record once and hands the controller its starting state.
/// A record from another boot is cleared without HID writes; a corrupt one is moved aside, never guessed from.
@MainActor
public struct LaunchRecovery {

    private let store: any RecoveryStore
    private let bootSessionID: String
    private let logger: any LogSink

    // MARK: - Lifecycle

    public init(store: any RecoveryStore, bootSessionID: String, logger: any LogSink) {
        self.store = store
        self.bootSessionID = bootSessionID
        self.logger = logger
    }

    // MARK: - Public

    public func load() -> LaunchRecoveryResult {
        switch store.load() {
        case .none:
            return .nothing
        case .corrupt:
            attempt("move corrupt recovery record aside") { try store.moveCorruptAside() }
            return .corruptMovedAside
        case .record(let record):
            guard record.bootSessionID == bootSessionID else {
                attempt("clear recovery record from an earlier boot") { try store.clear() }
                return .nothing
            }
            return record.devices.isEmpty ? .nothing : .held(record.devices)
        }
    }
}

// MARK: - Private

private extension LaunchRecovery {

    func attempt(_ what: String, _ operation: () throws -> Void) {
        do {
            try operation()
        } catch {
            logger.log(.error, "Raw Mouse: could not \(what)")
        }
    }
}
