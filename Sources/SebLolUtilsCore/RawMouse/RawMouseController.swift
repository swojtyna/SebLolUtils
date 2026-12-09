import Foundation

/// Holds every mouse at acceleration -1 while the match is active and gives the original values back otherwise.
/// Level-triggered: every event recomputes `isDesired` and reconciles (`hold()` or `release()`); running it twice
/// writes nothing the second time. Rules: `.ai/research/raw-mouse.md` §2–3.
@MainActor
public final class RawMouseController {

    nonisolated public static let tickInterval: TimeInterval = 2

    // MARK: - Properties

    public private(set) var status: RawMouseStatus = .off
    public private(set) var recoveryNotice: RecoveryNotice?
    public var policy: ActivationPolicy {
        inputs.policy
    }
    /// Called after `status` or `recoveryNotice` changed.
    public var onChange: (() -> Void)?

    private let env: RawMouseEnvironment
    private let journal: RawMouseJournal
    private let holder: RawMouseHolder
    private let restorer: RawMouseRestorer
    /// Enabled, policy, sleeping, session and terminating, in the host's `FeatureContext` shape; the league is read from
    /// the game monitor whenever the controller decides.
    private var inputs: FeatureContext
    private var isLaunched = false
    /// "Restore Now" during a match: stay released until the match ends (alt-tabbing does not end it).
    private var isSuspended = false
    /// Launch found a crashed session to give back: the notice waits until the restore really succeeded.
    private var isCrashRestorePending = false
    private var state = RawMouseDeviceState()
    private var blocksTermination = false
    /// Display names from the latest scan, for the conflict status only (never persisted).
    private var deviceNames: [PointerDeviceID: String] = [:]

    // MARK: - Lifecycle

    public init(environment: RawMouseEnvironment, policy: ActivationPolicy = .whileFrontmost) {
        env = environment
        journal = RawMouseJournal(
            journal: environment.journal,
            bootSessionID: environment.system.bootSessionID,
            clock: environment.clock,
            logger: environment.logger,
        )
        holder = RawMouseHolder(
            devices: environment.devices,
            clock: environment.clock,
            logger: environment.logger,
            journal: journal,
        )
        restorer = RawMouseRestorer(devices: environment.devices, logger: environment.logger, journal: journal)
        inputs = FeatureContext(policy: policy)
    }

    // MARK: - Public

    /// Launch recovery (§3.3, regardless of the toggle), then subscribes to events. Inputs set before this are kept,
    /// but nothing is written until recovery has loaded the record.
    public func launch() {
        guard !isLaunched else {
            return
        }
        isLaunched = true
        let recovered = loadRecord()
        subscribe()
        isCrashRestorePending = recovered && !isDesired
        reconcile()
    }

    public func setEnabled(_ enabled: Bool) {
        inputs.isEnabled = enabled
        reconcile()
    }

    public func setPolicy(_ newPolicy: ActivationPolicy) {
        inputs.policy = newPolicy
        reconcile()
    }

    /// Restores now and, during a match, stays released until the match ends. Also retries a pending restore.
    public func restoreNow() {
        if isGameActive {
            isSuspended = true
        }
        reconcile()
    }

    /// Forgets a write failure or conflict and tries again.
    public func retry() {
        state.resetSession()
        reconcile()
    }

    /// Quit / signal path: synchronous release. A failed restore stays on disk for the next launch.
    public func shutdown() {
        inputs.isTerminating = true
        reconcile()
        env.timer.stop()
    }

    /// The game monitor changed. Its owner routes changes here (the controller never subscribes to it), so other
    /// listeners such as the menu can react after Raw Mouse in a fixed order.
    public func gameChanged() {
        reconcile()
    }

    public func clearRecoveryNotice() {
        setNotice(nil)
    }
}

// MARK: - Private

private extension RawMouseController {

    var isGameActive: Bool {
        env.game.state.match.isActive(under: inputs.policy)
    }

    var isDesired: Bool {
        var context = inputs
        context.league = env.game.state
        return context.isDesired && !isSuspended
    }

    // MARK: Events

    func subscribe() {
        env.devices.onEvent = { [weak self] event in self?.handle(event) }
        env.system.onEvent = { [weak self] event in self?.handle(event) }
    }

    /// Only a `.removed` event proves a device is gone; any event re-reads everything.
    func handle(_ event: PointerDeviceEvent) {
        if case .removed(let id) = event, state.deviceRemoved(id) {
            persist()
        }
        reconcile()
    }

    func handle(_ event: SystemEvent) {
        switch event {
        case .willSleep:
            inputs.isSleeping = true
        case .didWake:
            inputs.isSleeping = false
        case .sessionResigned:
            inputs.isSessionActive = false
        case .sessionActivated:
            inputs.isSessionActive = true
        }
        reconcile()
    }

    func reconcile() {
        guard isLaunched else {
            return
        }
        if env.game.state.match == .notRunning {
            isSuspended = false
        }
        let present = env.devices.currentDevices()
        present.forEach { deviceNames[$0.id] = $0.name }
        if state.dropGone(present: Set(present.map(\.id))) {
            persist()
        }
        if isDesired {
            holder.hold(present, in: &state)
        } else {
            restorer.release(present, in: &state)
        }
        updateTimer()
        updateTerminationGuard()
        updateCrashNotice()
        updateStatus()
    }

    // MARK: Recovery

    /// Returns true when a record from this boot was loaded as held state.
    func loadRecord() -> Bool {
        switch journal.load() {
        case .nothing:
            return false
        case .corruptMovedAside:
            setNotice(.corruptRecordMovedAside)
            return false
        case .held(let entries):
            state.adoptRecovered(entries)
            return true
        }
    }

    // MARK: State

    func updateTimer() {
        let shouldTick = isDesired || !state.held.isEmpty
        if shouldTick, !env.timer.isRunning {
            env.timer.start(every: Self.tickInterval) { [weak self] in self?.reconcile() }
        } else if !shouldTick, env.timer.isRunning {
            env.timer.stop()
        }
    }

    func updateTerminationGuard() {
        guard blocksTermination != !state.held.isEmpty else {
            return
        }
        blocksTermination = !state.held.isEmpty
        env.termination.setSuddenTerminationAllowed(!blocksTermination)
    }

    func updateStatus() {
        let newStatus = currentStatus()
        guard newStatus != status else {
            return
        }
        status = newStatus
        onChange?()
    }

    func currentStatus() -> RawMouseStatus {
        let conflict = state.conflicts.firstConflicted(in: state.held).map { entry in
            (
                deviceName: deviceNames[entry.deviceID] ?? "the mouse",
                suspectedApps: ThirdPartyTools.suspectedPointerTools(runningBundleIDs: env.system.runningBundleIDs()),
            )
        }
        return RawMouseStatus(
            isEnabled: inputs.isEnabled,
            isDesired: isDesired,
            heldCount: state.held.count,
            holdFailed: state.lastHoldFailed,
            conflict: conflict,
        )
    }

    /// "Restored after crash" only once nothing is held any more; a new match takes over the recorded entries.
    func updateCrashNotice() {
        guard isCrashRestorePending, isDesired || state.held.isEmpty else {
            return
        }
        isCrashRestorePending = false
        if !isDesired {
            setNotice(.restoredAfterCrash)
        }
    }

    func setNotice(_ notice: RecoveryNotice?) {
        guard notice != recoveryNotice else {
            return
        }
        recoveryNotice = notice
        onChange?()
    }

    /// Saves the record entries, or clears the record when there are none.
    func persist() {
        journal.write(state.recordEntries)
    }
}
