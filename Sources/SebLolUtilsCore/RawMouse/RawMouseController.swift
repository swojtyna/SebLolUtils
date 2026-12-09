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
    /// "Restore Now" during a match: stay released until the game stops being active.
    private var isSuspended = false
    private var held: [HeldDevice] = []
    /// Devices that already read -1 with no record: the user's own choice, never touched this session.
    private var ignored: Set<PointerDeviceID> = []
    /// Last entry of every device this app wrote -1 to (registry ids are unique within a boot). Such a device reading
    /// -1 without an entry is ours, never the user's choice.
    private var written: [PointerDeviceID: HeldDevice] = [:]
    private var conflicts = ConflictTracker()
    private var lastHoldFailed = false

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
        reconcile()
        if recovered, !isDesired {
            setNotice(.restoredAfterCrash)
        }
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
        env.devices.onEvent = { [weak self] _ in self?.reconcile() }
        env.game.onChange = { [weak self] _ in self?.reconcile() }
        env.system.onEvent = { [weak self] event in self?.handle(event) }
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
        if !isGameActive {
            isSuspended = false
        }
        if isDesired {
            hold()
        } else {
            release()
        }
        updateTimer()
        updateStatus()
    }

    // MARK: Recovery

    /// Returns true when a record from this boot was loaded as held state.
    func loadRecord() -> Bool {
        switch env.store.load() {
        case .none:
            return false
        case .corrupt:
            attempt("move corrupt recovery record aside") { try env.store.moveCorruptAside() }
            setNotice(.corruptRecordMovedAside)
            return false
        case .record(let record):
            guard record.bootSessionID == env.system.bootSessionID else {
                attempt("clear recovery record from an earlier boot") { try env.store.clear() }
                return false
            }
            held = record.devices
            held.forEach { written[$0.deviceID] = $0 }
            return !held.isEmpty
        }
    }

    // MARK: Hold

    func hold() {
        let present = env.devices.currentDevices()
        dropVanished(present: Set(present.map(\.id)))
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
            guard current != Self.rawValue, !conflicts.isConflicted(device.id) else {
                return true
            }
            return reassert(at: index, current: current)
        }
        guard !ignored.contains(device.id) else {
            return true
        }
        guard current != Self.rawValue else {
            adoptOrIgnore(device.id)
            return true
        }
        held.append(makeEntry(for: device, original: current))
        return persistThenWriteRaw(device.id)
    }

    func reassert(at index: Int, current: Int32) -> Bool {
        if case .stop(let before) = conflicts.registerRewrite(of: held[index], at: now) {
            if let before {
                held[index] = before
                persist()
            }
            env.logger?.log(.info, "Raw Mouse: another writer keeps changing a device; stopped rewriting it")
            return true
        }
        held[index].original = current
        held[index].globalAtCapture = env.devices.systemAcceleration()
        return persistThenWriteRaw(held[index].deviceID)
    }

    /// A device at -1 with no entry: ours if this app wrote it this boot (re-adopt its last entry), else the user's.
    func adoptOrIgnore(_ id: PointerDeviceID) {
        guard let entry = written[id] else {
            ignored.insert(id)
            return
        }
        held.append(entry)
        persist()
    }

    /// Write-ahead: the record holds the entry before the HID write. When the write reports failure the device is read
    /// again: at -1 it landed after all; unreadable keeps the entry (it may be ours); any other value drops it.
    func persistThenWriteRaw(_ id: PointerDeviceID) -> Bool {
        guard persist() else {
            removeHeld(id)
            return false
        }
        if let index = heldIndex(of: id) {
            written[id] = held[index]
        }
        if env.devices.setAcceleration(Self.rawValue, of: id) {
            return true
        }
        env.logger?.log(.error, "Raw Mouse: writing -1 failed")
        let current = env.devices.acceleration(of: id)
        if current == Self.rawValue {
            return true
        }
        if current != nil {
            removeHeld(id)
            persist()
        }
        return false
    }

    func dropVanished(present: Set<PointerDeviceID>) {
        ignored.formIntersection(present)
        let vanished = held.map(\.deviceID).filter { !present.contains($0) }
        guard !vanished.isEmpty else {
            return
        }
        vanished.forEach(removeHeld)
        persist()
    }

    // MARK: Release

    func release() {
        let before = held
        held = held.filter { !restore($0) }
        if held != before {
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
            // Unreadable but still present (HID down after wake): keep it and retry on the next tick.
            return !env.devices.currentDevices().contains { $0.id == id }
        }
        guard current == Self.rawValue else {
            return true
        }
        guard let value = restoreValue(for: entry, system: env.devices.systemAcceleration()) else {
            env.logger?.log(.error, "Raw Mouse: no safe value to restore; leaving the device alone")
            return true
        }
        guard env.devices.setAcceleration(value, of: id) else {
            env.logger?.log(.error, "Raw Mouse: restore write failed; will retry")
            return false
        }
        return true
    }

    // MARK: State

    func resetSession() {
        ignored.removeAll()
        conflicts.reset()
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

    func updateStatus() {
        let newStatus = currentStatus()
        guard newStatus != status else {
            return
        }
        status = newStatus
        onChange?()
    }

    func currentStatus() -> RawMouseStatus {
        if !isDesired, !held.isEmpty {
            return .restorePending
        }
        guard isEnabled else {
            return .off
        }
        guard isDesired else {
            return .waitingForGame
        }
        if lastHoldFailed {
            return .writeFailed
        }
        if let entry = conflicts.firstConflicted(in: held) {
            let apps = KnownBundleIDs.suspectedPointerTools(running: env.system.runningBundleIDs())
            return .conflict(deviceName: entry.name, suspectedApps: apps)
        }
        return .active(deviceCount: held.count)
    }

    func setNotice(_ notice: RecoveryNotice?) {
        guard notice != recoveryNotice else {
            return
        }
        recoveryNotice = notice
        onChange?()
    }

    // MARK: Record

    /// Saves the held entries, or clears the record when there are none. Returns false when the store failed.
    @discardableResult
    func persist() -> Bool {
        guard !held.isEmpty else {
            return attempt("clear recovery record") { try env.store.clear() }
        }
        let record = RecoveryRecord(bootSessionID: env.system.bootSessionID, updatedAt: now, devices: held)
        return attempt("save recovery record") { try env.store.save(record) }
    }

    @discardableResult
    func attempt(_ what: String, _ operation: () throws -> Void) -> Bool {
        do {
            try operation()
            return true
        } catch {
            env.logger?.log(.error, "Raw Mouse: could not \(what)")
            return false
        }
    }

    func makeEntry(for device: PointerDevice, original: Int32) -> HeldDevice {
        HeldDevice(
            registryID: device.id.registryID,
            key: device.accelerationKey,
            original: original,
            globalAtCapture: env.devices.systemAcceleration(),
            name: device.name,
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
    }
}
