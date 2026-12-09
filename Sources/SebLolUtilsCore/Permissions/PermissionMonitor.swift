import Foundation

/// Knows which permissions are granted, for the permissions registered features declare (`track(_:)`); others are
/// never read. Re-reads on every change signal (`PermissionChangeSignal`) and polls every second while an enabled
/// feature waits for one, so a grant in System Settings starts the feature without a relaunch, or while an active
/// feature uses one, so a revocation stops it. Asks macOS for each permission at most once per launch.
/// Still denied `staleHintDelay` after the user went to System Settings for it: most likely an entry left over from an
/// older build (it shows on, but macOS ties it to the old code signature), so `staleHints` offers remove-and-add.
@MainActor
public final class PermissionMonitor {

    nonisolated public static let pollInterval: TimeInterval = 1
    nonisolated public static let staleHintDelay: TimeInterval = 10

    // MARK: - Properties

    /// Called when a poll tick or a change signal found a change. Explicit `refresh()` calls report through their
    /// return value.
    public var onChange: (() -> Void)?
    public private(set) var granted: Set<Permission> = []
    /// Granted in System Settings but usable only after a relaunch (`PermissionStatus.needsRelaunch`). Not in
    /// `granted`, so the features stay released; polling goes on in case macOS applies it after all.
    public private(set) var needsRelaunch: Set<Permission> = []
    /// Denied although the user went to System Settings for it at least `staleHintDelay` ago.
    public private(set) var staleHints: Set<Permission> = []

    private let service: any PermissionService
    private let timer: any RepeatingTimer
    private let clock: (any WallClock)?
    private let signals: [any PermissionChangeSignal]
    private var tracked: Set<Permission> = []
    private var needed: Set<Permission> = []
    private var inUse: Set<Permission> = []
    private var requested: Set<Permission> = []
    /// When the user last went to System Settings (or got the system prompt) for a permission not granted yet.
    private var settingsVisits: [Permission: Date] = [:]

    // MARK: - Lifecycle

    /// - Parameters:
    ///   - clock: nil = no stale-entry hints.
    ///   - signals: change hints; each one triggers a re-read.
    public init(
        service: any PermissionService,
        timer: any RepeatingTimer,
        clock: (any WallClock)? = nil,
        signals: [any PermissionChangeSignal] = [],
    ) {
        self.service = service
        self.timer = timer
        self.clock = clock
        self.signals = signals
        for signal in signals {
            signal.onSignal = { [weak self] in self?.tick() }
        }
    }

    // MARK: - Public

    /// The permissions any registered feature declares. Reads their status once.
    public func track(_ permissions: Set<Permission>) {
        tracked = permissions
        refresh()
    }

    /// Re-reads every tracked permission. Returns true when something changed.
    @discardableResult
    public func refresh() -> Bool {
        let statuses = Dictionary(uniqueKeysWithValues: tracked.map { ($0, service.probe($0).status) })
        let nowGranted = Set(statuses.filter { $0.value == .granted }.keys)
        let nowNeedsRelaunch = Set(statuses.filter { $0.value == .needsRelaunch }.keys)
        nowGranted.forEach { settingsVisits[$0] = nil }
        let nowStale = staleHints(denied: Set(statuses.filter { $0.value == .denied }.keys))
        guard nowGranted != granted || nowNeedsRelaunch != needsRelaunch || nowStale != staleHints else {
            return false
        }
        granted = nowGranted
        needsRelaunch = nowNeedsRelaunch
        staleHints = nowStale
        updateTimer()
        return true
    }

    /// The permissions enabled features need right now; polls while any of them is missing.
    public func wait(for permissions: Set<Permission>) {
        needed = permissions.intersection(tracked)
        updateTimer()
    }

    /// The permissions active features rely on right now; polls while any is in use, to notice a revocation.
    public func watch(_ permissions: Set<Permission>) {
        inUse = permissions.intersection(tracked)
        updateTimer()
    }

    /// Prompts for each missing permission, once per launch.
    public func request(_ permissions: Set<Permission>) {
        for permission in permissions.intersection(tracked).subtracting(granted).subtracting(requested) {
            requested.insert(permission)
            visitSettings(permission)
            service.request(permission)
        }
    }

    public func openSettings(_ permission: Permission) {
        visitSettings(permission)
        service.openSettings(permission)
    }

    /// Every tracked permission's raw macOS answers, read now, plus the stale-entry hint state. Never prompts.
    public func diagnostics() -> [String] {
        Permission.allCases.filter(tracked.contains).map { permission in
            let line = service.probe(permission).diagnosticLine
            guard let visit = settingsVisits[permission], let now = clock?.now else {
                return line
            }
            let hint = staleHints.contains(permission) ? ", remove-and-add hint shown" : ""
            return line + "; Settings opened \(Int(now.timeIntervalSince(visit))) s ago" + hint
        }
    }
}

// MARK: - Private

private extension PermissionMonitor {

    var shouldPoll: Bool {
        !needed.subtracting(granted).isEmpty || !inUse.isEmpty
    }

    func staleHints(denied: Set<Permission>) -> Set<Permission> {
        guard let now = clock?.now else {
            return []
        }
        return denied.filter { permission in
            settingsVisits[permission].map { now.timeIntervalSince($0) >= Self.staleHintDelay } ?? false
        }
    }

    /// Restarts the hint delay: the user is about to change the setting again.
    func visitSettings(_ permission: Permission) {
        guard !granted.contains(permission), let now = clock?.now else {
            return
        }
        settingsVisits[permission] = now
        staleHints.remove(permission)
    }

    func updateTimer() {
        if shouldPoll, !timer.isRunning {
            timer.start(every: Self.pollInterval) { [weak self] in self?.tick() }
        } else if !shouldPoll, timer.isRunning {
            timer.stop()
        }
    }

    func tick() {
        if refresh() {
            onChange?()
        }
    }
}
