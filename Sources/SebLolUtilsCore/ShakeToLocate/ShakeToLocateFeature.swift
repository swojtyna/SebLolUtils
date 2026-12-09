/// Disable Shake to Locate: while the match is active, turns "Shake mouse pointer to locate" off and gives the user's
/// setting back afterwards (match ends or loses focus, toggle off, sleep, quit) and after a crash on the next launch.
///
/// Level-triggered like Raw Mouse: every `reconcile(_:)` compares the wish with what is held. Write-ahead: the original
/// is journaled before the call. Restore only while the preference still holds what we wrote; if the user turned shake
/// back on meanwhile, the user wins and the feature stays released until the match ends.
@MainActor
public final class ShakeToLocateFeature: Feature {

    // MARK: - Properties

    public let descriptor = ShakeToLocateMenuText.descriptor
    public var onChange: (() -> Void)?

    private let service: any FindCursorService
    private let journal: any Journal<ShakeToLocateRecord>
    private let bootSessionID: String
    private let termination: any TerminationGuard
    private let logger: any LogSink
    private var context = FeatureContext()
    private var held: ShakeToLocateRecord?
    private var status = ShakeToLocateStatus.idle
    private var notice: ShakeToLocateNotice?
    /// Restore Now or a user override: stay released until the match ends.
    private var isReleasedUntilMatchEnds = false

    // MARK: - Lifecycle

    /// - Parameter bootSessionID: stamped into the record for diagnostics; the persistent scope ignores it.
    public init(
        service: any FindCursorService,
        journal: any Journal<ShakeToLocateRecord>,
        bootSessionID: String,
        termination: any TerminationGuard,
        logger: any LogSink,
    ) {
        self.service = service
        self.journal = journal
        self.bootSessionID = bootSessionID
        self.termination = termination
        self.logger = logger
    }

    // MARK: - Feature

    public func launch(_ context: FeatureContext) {
        self.context = context
        guard service.isAvailable else {
            status = .unavailable
            return
        }
        recover(context)
        reconcile(context)
    }

    public func reconcile(_ context: FeatureContext) {
        self.context = context
        guard service.isAvailable else {
            return
        }
        let before = (status, held)
        if context.league.match == .notRunning {
            isReleasedUntilMatchEnds = false
        }
        if context.isDesired && !isReleasedUntilMatchEnds {
            hold()
        } else {
            release()
        }
        if before != (status, held) {
            onChange?()
        }
    }

    public func perform(_ command: FeatureCommand) {
        switch command {
        case .retry:
            status = held == nil ? .idle : status
            reconcile(context)
        case .restoreNow:
            isReleasedUntilMatchEnds = context.league.match != .notRunning
            if status == .restorePending {
                status = .active
            }
            reconcile(context)
        case .clearNotice:
            notice = nil
            onChange?()
        case .toggleOption:
            return // Shake to Locate has no sub-options.
        }
    }

    public func presentation(for context: FeatureContext) -> FeaturePresentation {
        ShakeToLocateMenuText.presentation(
            isEnabled: context.isEnabled,
            status: status,
            notice: notice,
            league: context.league,
        )
    }

    public func diagnostics() -> [String] {
        let preference = service.isAvailable ? service.preference().rawValue : "n/a"
        return [
            "Shake to Locate: enabled=\(context.isEnabled) available=\(service.isAvailable) status=\(status)",
            "Shake to Locate: preference=\(preference) held=\(held?.original.rawValue ?? "none")",
        ]
    }

    public func shutdown() {
        guard service.isAvailable else {
            return
        }
        release()
    }
}

// MARK: - Private

private extension ShakeToLocateFeature {

    func recover(_ context: FeatureContext) {
        let recovery = JournalRecovery(
            journal: journal,
            bootSessionID: bootSessionID,
            logger: logger,
            featureName: descriptor.title,
        )
        switch recovery.load() {
        case .nothing:
            break
        case .corruptMovedAside:
            notice = .corruptRecordMovedAside
        case .restore(let record) where context.isDesired && service.preference() == .disabled:
            adopt(record)
        case .restore(let record):
            restoreRecovered(record)
        }
    }

    func restoreRecovered(_ record: ShakeToLocateRecord) {
        switch restore(record) {
        case .restored:
            notice = .restoredAfterCrash
        case .userChanged:
            break
        case .failed:
            adopt(record)
            status = .restorePending
        }
    }

    func adopt(_ record: ShakeToLocateRecord) {
        held = record
        status = .active
        termination.setSuddenTerminationAllowed(false)
    }

    func hold() {
        if held != nil {
            keepHolding()
            return
        }
        guard status != .applyFailed else {
            return
        }
        switch service.preference() {
        case .disabled:
            status = .alreadyOff
        case .unrecognized:
            status = .unrecognizedSetting
        case let original:
            apply(original: original)
        }
    }

    /// The user turned shake back on while we held it: the user wins for the rest of the match.
    func keepHolding() {
        guard status != .restorePending, service.preference() != .disabled else {
            return
        }
        logger.log(.info, "Shake to Locate: turned back on by the user, released until the match ends")
        dropRecord()
        isReleasedUntilMatchEnds = true
        status = .idle
    }

    func apply(original: FindCursorPreference) {
        let record = ShakeToLocateRecord(bootSessionID: bootSessionID, original: original)
        do {
            try journal.save(record)
        } catch {
            logger.log(.error, "Shake to Locate: could not save the journal, nothing changed")
            status = .applyFailed
            return
        }
        service.setDisabled(true)
        guard service.preference() == .disabled else {
            logger.log(.error, "Shake to Locate: the call had no effect")
            clearJournal()
            status = .applyFailed
            return
        }
        adopt(record)
    }

    func release() {
        guard let held else {
            if status != .applyFailed || context.league.match == .notRunning || !context.isEnabled {
                status = .idle
            }
            return
        }
        switch restore(held) {
        case .restored, .userChanged:
            status = .idle
        case .failed:
            status = .restorePending
        }
    }

    func restore(_ record: ShakeToLocateRecord) -> ShakeToLocateRestoreOutcome {
        guard service.preference() == .disabled else {
            dropRecord()
            return .userChanged
        }
        service.setDisabled(false)
        if record.original == .absent {
            service.removePreference()
        }
        guard service.preference() != .disabled else {
            logger.log(.error, "Shake to Locate: could not turn shake back on, the journal stays")
            return .failed
        }
        dropRecord()
        return .restored
    }

    func dropRecord() {
        clearJournal()
        if held != nil {
            held = nil
            termination.setSuddenTerminationAllowed(true)
        }
    }

    func clearJournal() {
        do {
            try journal.clear()
        } catch {
            logger.log(.error, "Shake to Locate: could not clear the journal")
        }
    }
}
