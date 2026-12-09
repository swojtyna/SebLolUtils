import Foundation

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
    private let bootSessionID: String
    private let logger: any LogSink
    private let clock: any WallClock
    /// Journal, termination lease, notice; released (Restore Now or a user override) until the match ends.
    private let setting: SystemSettingFeature<ShakeToLocateRecord>
    private var context = FeatureContext()
    private var held: ShakeToLocateRecord?
    private var status = ShakeToLocateStatus.idle

    // MARK: - Lifecycle

    /// - Parameters:
    ///   - journal: nil when Application Support is unavailable; the feature then changes nothing (no temp-dir
    ///     fallback: a reboot would wipe the original).
    ///   - bootSessionID: stamped into the record for diagnostics; the persistent scope ignores it.
    public init(
        service: any FindCursorService,
        journal: (any Journal<ShakeToLocateRecord>)?,
        bootSessionID: String,
        termination: any TerminationGuard,
        logger: any LogSink,
        clock: any WallClock,
    ) {
        self.service = service
        self.clock = clock
        self.bootSessionID = bootSessionID
        self.logger = logger
        setting = SystemSettingFeature(
            journal: journal,
            bootSessionID: bootSessionID,
            termination: termination,
            logger: logger,
            featureName: "Shake to Locate",
        )
    }

    // MARK: - Feature

    public func launch(_ context: FeatureContext) {
        self.context = context
        guard service.isAvailable else {
            status = .unavailable
            recoverWithoutSkyLight()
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
        guard setting.hasJournal else {
            reportNoJournal()
            return
        }
        let before = (status, held)
        if context.league.match == .notRunning {
            setting.endRelease()
        }
        if context.isDesired && !setting.isReleased {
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
            if context.league.match == .notRunning {
                setting.endRelease()
            } else {
                setting.releaseUntilRunEnds()
            }
            if status == .restorePending {
                status = .active
            }
            reconcile(context)
        case .clearNotice:
            setting.clearNotice()
            onChange?()
        case .toggleOption:
            return // Shake to Locate has no sub-options.
        }
    }

    public func presentation(for context: FeatureContext) -> FeaturePresentation {
        ShakeToLocateMenuText.presentation(
            isEnabled: context.isEnabled,
            status: status,
            notice: setting.notice,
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

    enum Constants {

        static let maxRecordAge: TimeInterval = 7 * 24 * 3600
        /// A record dated further ahead means the clock was set back since: its age is unknown, so it counts as stale.
        static let maxFutureSkew: TimeInterval = 24 * 3600
    }

    func recover(_ context: FeatureContext) {
        guard let record = setting.recover(isStale: isStale) else {
            return
        }
        if context.isDesired && service.preference() == .disabled {
            adopt(record)
        } else {
            restoreRecovered(record)
        }
    }

    /// The private call is gone (e.g. after a macOS update) but a crash left shake off: put the preference back with
    /// public CFPreferences, which WindowServer applies at the next login, and drop the record.
    func reportNoJournal() {
        let wanted: ShakeToLocateStatus = context.isEnabled ? .noJournal : .idle
        if status != wanted {
            status = wanted
            onChange?()
        }
    }

    func recoverWithoutSkyLight() {
        guard let record = setting.recover(isStale: isStale) else {
            return
        }
        guard service.preference() == .disabled else {
            setting.clear()
            return
        }
        if record.original == .absent {
            service.removePreference()
        } else {
            service.enablePreference()
        }
        guard service.preference() != .disabled else {
            logger.log(.error, "Shake to Locate: could not write the preference back, the journal stays")
            return
        }
        logger.log(.info, "Shake to Locate: preference restored without SkyLight; applies at the next login")
        setting.clear()
        setting.show(.restoredAtNextLogin)
    }

    /// Older than a week: turning shake off in System Settings writes the same value, so it may be the user's choice
    /// by now (R2 S-L1). Dated more than a day in the future (clock set back): age unknown, stale too (R2V). Records
    /// without a date (older app versions) are restored as before.
    func isStale(_ record: ShakeToLocateRecord) -> Bool {
        guard let savedAt = record.savedAt else {
            return false
        }
        let age = clock.now.timeIntervalSince(savedAt)
        return age > Constants.maxRecordAge || age < -Constants.maxFutureSkew
    }

    func restoreRecovered(_ record: ShakeToLocateRecord) {
        switch restore(record) {
        case .restored:
            setting.show(.restoredAfterCrash)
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
        setting.setHolding(true)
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
        setting.releaseUntilRunEnds()
        status = .idle
    }

    func apply(original: FindCursorPreference) {
        let record = ShakeToLocateRecord(bootSessionID: bootSessionID, original: original, savedAt: clock.now)
        guard setting.save(record, failure: "could not save the journal, nothing changed") else {
            status = .applyFailed
            return
        }
        service.setDisabled(true)
        guard service.preference() == .disabled else {
            logger.log(.error, "Shake to Locate: the call had no effect")
            setting.clear()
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
        setting.clear()
        held = nil
        setting.setHolding(false)
    }
}
