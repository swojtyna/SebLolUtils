/// Bookkeeping shared by the features that change a macOS setting and must give it back (Hot Corners, Shake to Locate,
/// System Shortcuts): write-ahead journal save and clear with logging, the termination lease, "released until the run
/// ends" (after a failure, Restore Now or a user override), the one-time notice, and launch recovery. What to write
/// and when stays in each feature.
@MainActor
public final class SystemSettingFeature<Record: JournalRecord> {

    // MARK: - Properties

    public private(set) var notice: SystemSettingNotice?
    /// Nothing is applied again until the feature calls `endRelease()` (its run ended or the toggle went off).
    public private(set) var isReleased = false

    private let journal: any Journal<Record>
    private let bootSessionID: String
    private let termination: any TerminationGuard
    private let logger: any LogSink
    private let featureName: String
    private var isHolding = false

    // MARK: - Lifecycle

    /// - Parameter featureName: prefix for log lines, e.g. "Hot Corners".
    public init(
        journal: any Journal<Record>,
        bootSessionID: String,
        termination: any TerminationGuard,
        logger: any LogSink,
        featureName: String,
    ) {
        self.journal = journal
        self.bootSessionID = bootSessionID
        self.termination = termination
        self.logger = logger
        self.featureName = featureName
    }

    // MARK: - Public

    /// Launch recovery: reads the journal once and applies the record's scope. Returns the record to give back (only
    /// where the system still holds what the feature wrote); a corrupt journal is moved aside and noticed. A record
    /// `isStale` says is too old to trust (the user may have made the same change since) is dropped and noticed, so a
    /// persistent restore never undoes a later choice of the user.
    public func recover(isStale: (Record) -> Bool = { _ in false }) -> Record? {
        let recovery = JournalRecovery(
            journal: journal,
            bootSessionID: bootSessionID,
            logger: logger,
            featureName: featureName,
        )
        switch recovery.load() {
        case .nothing:
            return nil
        case .corruptMovedAside:
            notice = .corruptRecordMovedAside
            return nil
        case .restore(let record) where isStale(record):
            logger.log(.info, "\(featureName): crash journal too old to restore; dropped without writes")
            clear()
            notice = .staleRecordDropped
            return nil
        case .restore(let record):
            return record
        }
    }

    /// Write-ahead: call before changing the system. False (logged) means nothing may be written.
    @discardableResult
    public func save(_ record: Record, failure: String = "could not save the journal") -> Bool {
        do {
            try journal.save(record)
            return true
        } catch {
            logger.log(.error, "\(featureName): \(failure)")
            return false
        }
    }

    public func clear() {
        do {
            try journal.clear()
        } catch {
            logger.log(.error, "\(featureName): could not clear the journal")
        }
    }

    /// The termination lease follows whether anything is held; macOS hears changes only.
    public func setHolding(_ holding: Bool) {
        guard holding != isHolding else {
            return
        }
        isHolding = holding
        termination.setSuddenTerminationAllowed(!holding)
    }

    public func show(_ notice: SystemSettingNotice) {
        self.notice = notice
    }

    public func clearNotice() {
        notice = nil
    }

    public func releaseUntilRunEnds() {
        isReleased = true
    }

    public func endRelease() {
        isReleased = false
    }
}
