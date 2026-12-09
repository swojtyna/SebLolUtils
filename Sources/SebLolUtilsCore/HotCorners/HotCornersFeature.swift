/// Disable Hot Corners: zeroes every corner with an action for the whole game run (match client launched → exited,
/// not per focus, so ⌘Tab never restarts the Dock) and puts the originals back afterwards. One Dock restart each way,
/// none when nothing changes. Spec: `.ai/research/match-profile.md` A, ADR-018.
///
/// Rules: the journal is saved before any write; a corner is restored only while it still reads what the feature
/// wrote (a corner the user changed during the game is left alone); the journal survives reboots; a run that is
/// still going after a crash is adopted, otherwise the originals are given back on the next launch.
@MainActor
public final class HotCornersFeature: Feature {

    // MARK: - Properties

    public let descriptor = HotCornersMenuText.descriptor
    public var onChange: (() -> Void)?

    public private(set) var notice: HotCornersNotice?

    private let env: HotCornersEnvironment
    private var context = FeatureContext()
    /// Originals of the corners disabled this run; non-nil while applied (empty = nothing needed disabling).
    private var held: [HotCornerOriginal]?
    private var failure: HotCornersStatus?
    /// Set by a failure or Restore Now: nothing is applied again until League quits or the toggle goes off.
    private var isReleasedForRun = false

    // MARK: - Lifecycle

    public init(environment: HotCornersEnvironment) {
        env = environment
    }

    // MARK: - Public

    public var status: HotCornersStatus {
        if let failure {
            return failure
        }
        if let held {
            return .active(count: held.count)
        }
        guard context.isEnabled else {
            return .off
        }
        return isReleasedForRun && isRunGoing(context) ? .paused : .waitingForGame
    }

    // MARK: - Feature

    public func launch(_ context: FeatureContext) {
        self.context = context
        let recovery = JournalRecovery(
            journal: env.journal,
            bootSessionID: env.bootSessionID,
            logger: env.logger,
            featureName: "Hot Corners",
        )
        switch recovery.load() {
        case .nothing:
            break
        case .corruptMovedAside:
            notice = .corruptRecordMovedAside
        case .restore(let record):
            recover(record)
        }
    }

    public func reconcile(_ context: FeatureContext) {
        let before = status
        self.context = context
        if !isRunWanted(context) {
            isReleasedForRun = false
            if failure == .applyFailed || failure == .managed {
                failure = nil
            }
        }
        if isRunWanted(context), !isReleasedForRun {
            apply()
        } else {
            restore(restartingDock: true)
        }
        notifyIfChanged(from: before)
    }

    public func perform(_ command: FeatureCommand) {
        switch command {
        case .retry:
            failure = nil
            isReleasedForRun = false
            reconcile(context)
        case .restoreNow:
            isReleasedForRun = isRunGoing(context)
            restore(restartingDock: true)
        case .clearNotice:
            notice = nil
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
        restore(restartingDock: true)
    }
}

// MARK: - Private

private extension HotCornersFeature {

    /// The match client runs, whether in front or not (`whileRunning` regardless of the app-wide policy).
    func isRunGoing(_ context: FeatureContext) -> Bool {
        context.league.match != .notRunning
    }

    /// Sleep and session switches keep the run going: the Dock preferences belong to this user and need no restore.
    func isRunWanted(_ context: FeatureContext) -> Bool {
        context.isEnabled && context.hasPermissions && isRunGoing(context) && !context.isTerminating
    }

    func recover(_ record: HotCornersRecord) {
        held = record.originals
        if isRunWanted(context) {
            env.termination.setSuddenTerminationAllowed(false)
            env.logger.log(.info, "Hot Corners: adopted the run that was going when the app quit")
            return
        }
        restore(restartingDock: true)
        if held == nil {
            notice = .restoredAfterCrash
        }
    }

    func apply() {
        guard held == nil, failure == nil else {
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
        do {
            try env.journal.save(HotCornersRecord(bootSessionID: env.bootSessionID, originals: originals))
        } catch {
            fail(.applyFailed, "could not save the journal; nothing written")
            return
        }
        env.termination.setSuddenTerminationAllowed(false)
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
            do {
                try env.journal.clear()
            } catch {
                env.logger.log(.error, "Hot Corners: could not clear the journal")
            }
            env.termination.setSuddenTerminationAllowed(true)
        }
        held = nil
        if failure == .restorePending {
            failure = nil
        }
    }

    func fail(_ status: HotCornersStatus, _ message: String) {
        failure = status
        isReleasedForRun = true
        env.logger.log(.error, "Hot Corners: \(message)")
    }

    func notifyIfChanged(from before: HotCornersStatus) {
        if status != before {
            onChange?()
        }
    }
}
