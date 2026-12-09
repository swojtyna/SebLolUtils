/// Disable Hot Corners: zeroes every corner with an action for the whole League session (League client or match
/// client running, not per focus, so ⌘Tab never restarts the Dock) and puts the originals back after both have
/// exited. One Dock restart each way, none when nothing changes. Spec: `.ai/research/match-profile.md` A, ADR-018.
///
/// Rules: the Dock is never restarted while the match is frontmost (ADR-024: a restart can throw a fullscreen match
/// out of its Space), so apply, restore, Try Again and Restore Now wait until the match is not in front; only quitting
/// the app restores at once. The journal is saved before any write; a corner is restored only while it still reads
/// what the feature wrote (a corner the user changed during the game is left alone); the journal survives reboots; a
/// session that is still going after a crash is adopted, otherwise the originals are given back on the next launch.
@MainActor
public final class HotCornersFeature: Feature {

    // MARK: - Properties

    public let descriptor = HotCornersMenuText.descriptor
    public var onChange: (() -> Void)?

    public var notice: SystemSettingNotice? {
        setting.notice
    }

    private let env: HotCornersEnvironment
    /// Journal, termination lease, notice; released (by a failure or Restore Now) until League quits or the toggle
    /// goes off.
    private let setting: SystemSettingFeature<HotCornersRecord>
    private var context = FeatureContext()
    /// Originals of the corners disabled this run; non-nil while applied (empty = nothing needed disabling).
    private var held: [HotCornerOriginal]?
    private var failure: HotCornersStatus?
    /// A crash record whose restore had to wait for the match: show the notice once it is given back.
    private var isRecoveryDeferred = false

    // MARK: - Lifecycle

    public init(environment: HotCornersEnvironment) {
        env = environment
        setting = SystemSettingFeature(
            journal: environment.journal,
            bootSessionID: environment.bootSessionID,
            termination: environment.termination,
            logger: environment.logger,
            featureName: "Hot Corners",
        )
    }

    // MARK: - Public

    public var status: HotCornersStatus {
        if let failure {
            return failure
        }
        if !setting.hasJournal, context.isEnabled {
            return .noJournal
        }
        if let held {
            return isHoldWanted(context) ? .active(count: held.count) : .restoreDeferred(count: held.count)
        }
        guard context.isEnabled else {
            return .off
        }
        if setting.isReleased && isSessionGoing(context) {
            return .paused
        }
        return isSessionWanted(context) && !canRestartDock(context) ? .applyDeferred : .waitingForGame
    }

    // MARK: - Feature

    public func launch(_ context: FeatureContext) {
        self.context = context
        if let record = setting.recover() {
            recover(record)
        }
    }

    public func reconcile(_ context: FeatureContext) {
        let before = status
        self.context = context
        if !isSessionWanted(context) {
            setting.endRelease()
            if failure == .applyFailed || failure == .managed {
                failure = nil
            }
        }
        if isHoldWanted(context) {
            apply()
        } else {
            restore()
        }
        notifyIfChanged(from: before)
    }

    public func perform(_ command: FeatureCommand) {
        switch command {
        case .retry:
            failure = nil
            setting.endRelease()
            reconcile(context)
        case .restoreNow:
            if isSessionGoing(context) {
                setting.releaseUntilRunEnds()
            } else {
                setting.endRelease()
            }
            restore()
        case .clearNotice:
            setting.clearNotice()
        case .toggleOption:
            return // Hot Corners has no sub-options.
        }
        onChange?()
    }

    public func presentation(for context: FeatureContext) -> FeaturePresentation {
        HotCornersMenuText.presentation(
            isEnabled: context.isEnabled,
            status: status,
            notice: notice,
            league: context.league,
        )
    }

    public func diagnostics() -> [String] {
        let withAction = HotCorner.allCases.filter { env.corners.settings()[$0]?.hasAction == true }
        return [
            "Hot Corners: enabled=\(context.isEnabled) status=\(status)",
            "Hot Corners: corners with an action now: \(withAction.map(\.rawValue).joined(separator: ",")) "
                + "held=\((held ?? []).map(\.corner.rawValue).joined(separator: ","))",
        ]
    }

    public func shutdown() {
        context.isTerminating = true
        restore()
    }
}

// MARK: - Private

private extension HotCornersFeature {

    /// The League client or the match client runs, the match in front or not (regardless of the app-wide policy).
    func isSessionGoing(_ context: FeatureContext) -> Bool {
        context.league.match != .notRunning || context.league.isClientOpen
    }

    /// Sleep and session switches keep the session going: the Dock preferences belong to this user and need no
    /// restore.
    func isSessionWanted(_ context: FeatureContext) -> Bool {
        context.isEnabled && context.hasPermissions && isSessionGoing(context) && !context.isTerminating
    }

    func isHoldWanted(_ context: FeatureContext) -> Bool {
        isSessionWanted(context) && !setting.isReleased
    }

    /// ADR-024: no Dock restart while the match is frontmost, except when the app quits.
    func canRestartDock(_ context: FeatureContext) -> Bool {
        context.league.match != .frontmost || context.isTerminating
    }

    func recover(_ record: HotCornersRecord) {
        held = record.originals
        if isSessionWanted(context) {
            setting.setHolding(true)
            env.logger.log(.info, "Hot Corners: adopted the session that was going when the app quit")
            return
        }
        guard canRestartDock(context) else {
            setting.setHolding(true)
            isRecoveryDeferred = true
            env.logger.log(.info, "Hot Corners: restore after a crash waits until the match is not in front")
            return
        }
        restore()
        if held == nil {
            setting.show(.restoredAfterCrash)
        }
    }

    func apply() {
        guard held == nil, failure == nil, setting.hasJournal, canRestartDock(context) else {
            return
        }
        if env.corners.isManaged() {
            fail(.managed, "corner preferences are managed by a configuration profile")
            return
        }
        let current = env.corners.settings()
        let originals = HotCorner.allCases.compactMap { corner in
            current[corner].flatMap { $0.hasAction ? HotCornerOriginal(corner: corner, setting: $0) : nil }
        }
        guard !originals.isEmpty else {
            held = []
            return
        }
        write(originals)
    }

    func write(_ originals: [HotCornerOriginal]) {
        let record = HotCornersRecord(bootSessionID: env.bootSessionID, originals: originals)
        guard setting.save(record, failure: "could not save the journal; nothing written") else {
            failure = .applyFailed
            setting.releaseUntilRunEnds()
            return
        }
        setting.setHolding(true)
        held = originals
        do {
            try env.corners.write(Dictionary(uniqueKeysWithValues: originals.map { ($0.corner, .disabled) }))
        } catch {
            // The Dock has not read anything yet: put the originals back without a restart.
            restore(restartingDock: false)
            if failure == nil {
                fail(.applyFailed, "could not write the corners")
            }
            return
        }
        env.dock.restartDock()
        env.logger.log(.info, "Hot Corners: disabled \(originals.count) corner(s)")
    }

    /// Gives the originals back with one Dock restart; waits while the match is frontmost (ADR-024).
    func restore() {
        guard held?.isEmpty == true || canRestartDock(context) else {
            return
        }
        restore(restartingDock: true)
    }

    func restore(restartingDock: Bool) {
        guard let originals = held else {
            return
        }
        let plan = HotCornersRestorePlan(originals: originals, current: env.corners.settings())
        logUserChanged(plan.userChanged)
        if !plan.writes.isEmpty {
            do {
                try env.corners.write(plan.writes)
            } catch {
                failure = .restorePending
                env.logger.log(.error, "Hot Corners: could not restore the corners; kept in the journal")
                return
            }
            if restartingDock {
                env.dock.restartDock()
            }
        }
        finishRestore(hadRecord: !originals.isEmpty)
    }

    func logUserChanged(_ corners: [HotCorner]) {
        guard !corners.isEmpty else {
            return
        }
        let names = corners.map(\.rawValue).joined(separator: ",")
        env.logger.log(.info, "Hot Corners: left \(names) as the user set it")
    }

    func finishRestore(hadRecord: Bool) {
        if hadRecord {
            setting.clear()
            setting.setHolding(false)
        }
        held = nil
        if failure == .restorePending {
            failure = nil
        }
        if isRecoveryDeferred {
            isRecoveryDeferred = false
            setting.show(.restoredAfterCrash)
        }
    }

    func fail(_ status: HotCornersStatus, _ message: String) {
        failure = status
        setting.releaseUntilRunEnds()
        env.logger.log(.error, "Hot Corners: \(message)")
    }

    func notifyIfChanged(from before: HotCornersStatus) {
        if status != before {
            onChange?()
        }
    }
}
