import Foundation

/// Holds every mouse at acceleration -1 while the match is active and gives the original values back otherwise.
/// Level-triggered: every event recomputes `isDesired` and reconciles (`hold()` or `release()`); running it twice
/// writes nothing the second time. Rules: `.ai/research/raw-mouse.md` §2–3.
@MainActor
public final class RawMouseController {

    private static let rawValue = PointerDevice.rawAcceleration
    nonisolated public static let tickInterval: TimeInterval = 2

    // MARK: - Properties

    public private(set) var status: RawMouseStatus = .off
    public private(set) var recoveryNotice: RecoveryNotice?
    public private(set) var policy: ActivationPolicy
    /// Called after `status` or `recoveryNotice` changed.
    public var onChange: (() -> Void)?

    private let env: RawMouseEnvironment
    private var isEnabled = false
    private var isLaunched = false
    private var isSleeping = false
    private var isSessionActive = true
    private var isTerminating = false
    /// "Restore Now" during a match: stay released until the match ends (alt-tabbing does not end it).
    private var isSuspended = false
    /// Launch found a crashed session to give back: the notice waits until the restore really succeeded.
    private var isCrashRestorePending = false
    private var held: [HeldDevice] = []
    /// Devices that already read -1 with no record: the user's own choice, never touched this session.
    private var ignored: Set<PointerDeviceID> = []
    /// Every device this app wrote -1 to this boot. Such a device reading -1 without an entry is ours, never the user's.
    private var written = WriteLedger()
    private var conflicts = ConflictTracker()
    private var missedScans = MissedScanCounter()
    private var backoff = WriteRetryBackoff()
    private var lastHoldFailed = false
    private var blocksTermination = false
    /// Display names from the latest scan, for the conflict status only (never persisted).
    private var deviceNames: [PointerDeviceID: String] = [:]

    // MARK: - Lifecycle

    public init(environment: RawMouseEnvironment, policy: ActivationPolicy = .whileFrontmost) {
        env = environment
        self.policy = policy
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
        isEnabled = enabled
        reconcile()
    }

    public func setPolicy(_ newPolicy: ActivationPolicy) {
        policy = newPolicy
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
        resetSession()
        reconcile()
    }

    /// Quit / signal path: synchronous release. A failed restore stays on disk for the next launch.
    public func shutdown() {
        isTerminating = true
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
        env.game.state.match.isActive(under: policy)
    }

    var isDesired: Bool {
        isEnabled && isGameActive && !isSleeping && isSessionActive && !isTerminating && !isSuspended
    }

    var now: Date {
        env.clock.now
    }

    // MARK: Events

    func subscribe() {
        env.devices.onEvent = { [weak self] event in self?.handle(event) }
        env.system.onEvent = { [weak self] event in self?.handle(event) }
    }

    /// Only a `.removed` event proves a device is gone; any event re-reads everything.
    func handle(_ event: PointerDeviceEvent) {
        if case .removed(let id) = event, heldIndex(of: id) != nil {
            removeHeld(id)
            written.lostTrack(of: id, keepInRecord: false)
            persist()
        }
        reconcile()
    }

    func handle(_ event: SystemEvent) {
        switch event {
        case .willSleep:
            isSleeping = true
        case .didWake:
            isSleeping = false
        case .sessionResigned:
            isSessionActive = false
        case .sessionActivated:
            isSessionActive = true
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
        dropGone(present: Set(present.map(\.id)))
        if isDesired {
            hold(present)
        } else {
            release(present)
        }
        updateTimer()
        updateTerminationGuard()
        updateCrashNotice()
        updateStatus()
    }

    // MARK: Recovery

    /// Returns true when a record from this boot was loaded as held state.
    func loadRecord() -> Bool {
        let recovery = LaunchRecovery(store: env.store, bootSessionID: env.system.bootSessionID, logger: env.logger)
        switch recovery.load() {
        case .nothing:
            return false
        case .corruptMovedAside:
            setNotice(.corruptRecordMovedAside)
            return false
        case .held(let entries):
            held = entries
            held.forEach { written.wrote($0) }
            return true
        }
    }

    // MARK: Hold

    func hold(_ present: [PointerDevice]) {
        var failed = false
        for device in present where !hold(device) {
            failed = true
        }
        lastHoldFailed = failed
    }

    /// Returns false when writing -1 failed.
    func hold(_ device: PointerDevice) -> Bool {
        guard let current = env.devices.acceleration(of: device.id) else {
            return true
        }
        if let index = heldIndex(of: device.id) {
            return reassert(at: index, current: current)
        }
        return capture(device, current: current)
    }

    /// A device without an entry: capture its value (write-ahead, then -1), adopt it, or leave it to the user.
    func capture(_ device: PointerDevice, current: Int32) -> Bool {
        guard !ignored.contains(device.id) else {
            return true
        }
        guard current != Self.rawValue else {
            adoptOrIgnore(device.id)
            return true
        }
        guard backoff.canAttempt(device.id, at: now) else {
            return false
        }
        held.append(makeEntry(for: device, original: current))
        return persistThenWriteRaw(device.id)
    }

    /// A held device read `current`: if someone changed it, adopt the value and write -1 again (unless in conflict).
    func reassert(at index: Int, current: Int32) -> Bool {
        guard current != Self.rawValue, !conflicts.isConflicted(held[index].deviceID) else {
            return true
        }
        if case .stop(let before) = conflicts.registerRewrite(of: held[index], at: now) {
            if let before {
                held[index] = before
                written.update(before)
                persist()
            }
            env.logger.log(.info, "Raw Mouse: another writer keeps changing a device; stopped rewriting it")
            return true
        }
        held[index].original = current
        held[index].globalAtCapture = env.devices.systemAcceleration()
        return persistThenWriteRaw(held[index].deviceID)
    }

    /// A device at -1 with no entry: ours if this app wrote it this boot (re-adopt its last entry), else the user's.
    func adoptOrIgnore(_ id: PointerDeviceID) {
        guard let entry = written.entry(for: id) else {
            ignored.insert(id)
            return
        }
        held.append(entry)
        written.wrote(entry)
        persist()
    }

    /// Write-ahead: the record holds the entry before the HID write. When the write reports failure the device is read
    /// again: at -1 it landed after all; unreadable keeps the entry (it may be ours); any other value drops it.
    func persistThenWriteRaw(_ id: PointerDeviceID) -> Bool {
        guard persist() else {
            removeHeld(id)
            backoff.recordFailure(of: id, at: now)
            return false
        }
        if let index = heldIndex(of: id) {
            written.wrote(held[index])
        }
        let current = writeRaw(id)
        guard current != Self.rawValue else {
            backoff.recordSuccess(of: id)
            return true
        }
        writeFailed(id, current: current)
        return false
    }

    /// Unreadable after the failed write keeps the entry (it may be ours); a real value drops it.
    func writeFailed(_ id: PointerDeviceID, current: Int32?) {
        if backoff.recordFailure(of: id, at: now) {
            env.logger.log(.error, "Raw Mouse: writing -1 failed; retrying with backoff")
        }
        if current != nil {
            removeHeld(id)
            written.settled(id)
            persist()
        }
    }

    /// The value after writing -1: -1 when it landed, even if the write reported failure.
    func writeRaw(_ id: PointerDeviceID) -> Int32? {
        env.devices.setAcceleration(Self.rawValue, of: id) ? Self.rawValue : env.devices.acceleration(of: id)
    }

    /// Drops held entries missing from three non-empty scans in a row; an empty scan proves nothing.
    func dropGone(present: Set<PointerDeviceID>) {
        if !present.isEmpty {
            ignored.formIntersection(present)
        }
        let gone = missedScans.record(scan: present, tracked: held.map(\.deviceID))
        guard !gone.isEmpty else {
            return
        }
        for id in gone {
            removeHeld(id)
            written.lostTrack(of: id, keepInRecord: true)
        }
        persist()
    }

    // MARK: Release

    /// Restores held entries, and present devices this app wrote whose entry was dropped (they come back at -1).
    func release(_ present: [PointerDevice]) {
        let before = recordEntries
        held += written.awaitingRestore(present: present.map(\.id), held: Set(held.map(\.deviceID)))
        held = held.filter { entry in
            let done = restore(entry)
            if done {
                written.settled(entry.deviceID)
            }
            return !done
        }
        if recordEntries != before {
            persist()
        }
        if held.isEmpty {
            resetSession()
        }
    }

    /// Returns true when the entry can be dropped: restored, or the value is no longer ours (never clobber).
    func restore(_ entry: HeldDevice) -> Bool {
        let id = entry.deviceID
        guard let current = env.devices.acceleration(of: id) else {
            // Unreadable (HID down after wake): keep it; `dropGone` decides when the device is really gone.
            return false
        }
        guard current == Self.rawValue else {
            return true
        }
        guard let value = restoreValue(for: entry, system: env.devices.systemAcceleration()) else {
            env.logger.log(.error, "Raw Mouse: no safe value to restore; leaving the device alone")
            return true
        }
        guard env.devices.setAcceleration(value, of: id) else {
            env.logger.log(.error, "Raw Mouse: restore write failed; will retry")
            return false
        }
        return true
    }

    // MARK: State

    func resetSession() {
        ignored.removeAll()
        conflicts.reset()
        backoff.reset()
        lastHoldFailed = false
    }

    func updateTimer() {
        let shouldTick = isDesired || !held.isEmpty
        if shouldTick, !env.timer.isRunning {
            env.timer.start(every: Self.tickInterval) { [weak self] in self?.reconcile() }
        } else if !shouldTick, env.timer.isRunning {
            env.timer.stop()
        }
    }

    func updateTerminationGuard() {
        guard blocksTermination != !held.isEmpty else {
            return
        }
        blocksTermination = !held.isEmpty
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
        let conflict = conflicts.firstConflicted(in: held).map { entry in
            (
                deviceName: deviceNames[entry.deviceID] ?? "the mouse",
                suspectedApps: ThirdPartyTools.suspectedPointerTools(runningBundleIDs: env.system.runningBundleIDs()),
            )
        }
        return RawMouseStatus(
            isEnabled: isEnabled,
            isDesired: isDesired,
            heldCount: held.count,
            holdFailed: lastHoldFailed,
            conflict: conflict,
        )
    }

    /// "Restored after crash" only once nothing is held any more; a new match takes over the recorded entries.
    func updateCrashNotice() {
        guard isCrashRestorePending, isDesired || held.isEmpty else {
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

    // MARK: Record

    /// Held entries plus dropped devices that may still be at -1 (missed scans).
    var recordEntries: [HeldDevice] {
        held + written.recordedEntries(excluding: Set(held.map(\.deviceID)))
    }

    /// Saves the record entries, or clears the record when there are none. Returns false when the store failed.
    @discardableResult
    func persist() -> Bool {
        RecoveryRecordWriter(
            store: env.store,
            bootSessionID: env.system.bootSessionID,
            clock: env.clock,
            logger: env.logger,
        ).write(recordEntries)
    }

    func makeEntry(for device: PointerDevice, original: Int32) -> HeldDevice {
        HeldDevice(
            registryID: device.id.registryID,
            key: device.accelerationKey,
            original: original,
            globalAtCapture: env.devices.systemAcceleration(),
            vendorID: device.vendorID,
            productID: device.productID,
        )
    }

    func heldIndex(of id: PointerDeviceID) -> Int? {
        held.firstIndex { $0.registryID == id.registryID }
    }

    func removeHeld(_ id: PointerDeviceID) {
        held.removeAll { $0.registryID == id.registryID }
        conflicts.forget(id)
        missedScans.forget(id)
    }
}
