import Foundation

/// Knows which permissions are granted, for the permissions registered features declare (`track(_:)`); others are
/// never read. macOS answers this process's own reads once (.ai/research/permissions.md), so the monitor keeps two
/// views: what the process read at launch (what its event tap and key poster can use) and what a fresh process reads
/// now (`PermissionService.probeLive`, the truth in System Settings). Live reads run on every change signal, on
/// `refresh()`, and every second while an enabled feature waits for a permission nobody has granted yet. A grant made
/// while the app runs is `needsRelaunch`; the app controller relaunches for it (`PermissionRelaunch`).
@MainActor
public final class PermissionMonitor {

    nonisolated public static let pollInterval: TimeInterval = 1

    // MARK: - Properties

    /// Called when a live read found a change.
    public var onChange: (() -> Void)?
    public private(set) var granted: Set<Permission> = []
    /// Granted in System Settings after launch: usable only after a relaunch. Not in `granted`, so the features stay
    /// released.
    public private(set) var needsRelaunch: Set<Permission> = []

    private let service: any PermissionService
    private let timer: any RepeatingTimer
    private let signals: [any PermissionChangeSignal]
    private var tracked: Set<Permission> = []
    private var atLaunch: [Permission: PermissionProbe] = [:]
    private var live: [Permission: PermissionProbe] = [:]
    private var needed: Set<Permission> = []
    private var requested: Set<Permission> = []
    private var isReading = false
    private var readsAgain = false

    // MARK: - Lifecycle

    /// - Parameter signals: change hints; each one triggers a live read.
    public init(service: any PermissionService, timer: any RepeatingTimer, signals: [any PermissionChangeSignal] = []) {
        self.service = service
        self.timer = timer
        self.signals = signals
        for signal in signals {
            signal.onSignal = { [weak self] in self?.refresh() }
        }
    }

    // MARK: - Public

    /// The permissions any registered feature declares. Reads them in this process once: right at launch that answer
    /// is current, and it is the one this process keeps.
    public func track(_ permissions: Set<Permission>) {
        tracked = permissions
        atLaunch = Dictionary(uniqueKeysWithValues: permissions.map { ($0, service.probeInProcess($0)) })
        live = atLaunch
        update()
    }

    /// Starts a live read; a change arrives through `onChange`. Reads asked for while one runs share one more read.
    public func refresh() {
        guard !tracked.isEmpty else {
            return
        }
        guard !isReading else {
            readsAgain = true
            return
        }
        isReading = true
        service.probeLive { [weak self] probes in self?.received(probes) }
    }

    /// The permissions enabled features need right now; polls while one of them is not granted anywhere yet.
    public func wait(for permissions: Set<Permission>) {
        needed = permissions.intersection(tracked)
        updateTimer()
    }

    /// Asks once per launch for each permission still missing: the macOS prompt while the app has no entry in the list
    /// (macOS shows it only then), otherwise System Settings at the list (AltTab does the same).
    public func request(_ permissions: Set<Permission>) {
        let missing = permissions.intersection(tracked).subtracting(granted).subtracting(needsRelaunch)
        for permission in missing.subtracting(requested) {
            requested.insert(permission)
            if live[permission]?.access == .unknown {
                service.request(permission)
            } else {
                service.openSettings(permission)
            }
        }
    }

    public func openSettings(_ permission: Permission) {
        service.openSettings(permission)
    }

    /// One line per tracked permission: this process's launch answers, the latest live answers, the verdict.
    public func diagnostics() -> [String] {
        Permission.allCases.filter(tracked.contains).compactMap { permission in
            guard let launch = atLaunch[permission], let now = live[permission] else {
                return nil
            }
            return "\(permission.title): at launch \(launch.diagnosticText); now \(now.diagnosticText) -> "
                + status(permission).diagnosticName
        }
    }
}

// MARK: - Private

private extension PermissionMonitor {

    var shouldPoll: Bool {
        !needed.subtracting(granted).subtracting(needsRelaunch).isEmpty
    }

    func status(_ permission: Permission) -> PermissionStatus {
        PermissionStatus(
            atLaunch: atLaunch[permission]?.access ?? .unknown,
            live: live[permission]?.access ?? .unknown,
        )
    }

    func received(_ probes: [PermissionProbe]) {
        isReading = false
        for probe in probes where tracked.contains(probe.permission) {
            live[probe.permission] = probe
        }
        if update() {
            onChange?()
        }
        if readsAgain {
            readsAgain = false
            refresh()
        }
    }

    /// Recomputes both sets from the reads. Returns true when one changed.
    @discardableResult
    func update() -> Bool {
        let nowGranted = tracked.filter { status($0) == .granted }
        let nowNeedsRelaunch = tracked.filter { status($0) == .needsRelaunch }
        let changed = nowGranted != granted || nowNeedsRelaunch != needsRelaunch
        granted = nowGranted
        needsRelaunch = nowNeedsRelaunch
        updateTimer()
        return changed
    }

    func updateTimer() {
        if shouldPoll, !timer.isRunning {
            timer.start(every: Self.pollInterval) { [weak self] in self?.refresh() }
        } else if !shouldPoll, timer.isRunning {
            timer.stop()
        }
    }
}
