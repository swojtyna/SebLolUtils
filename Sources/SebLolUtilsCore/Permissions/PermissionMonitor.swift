import Foundation

/// Knows which permissions are granted, for the permissions registered features declare (`track(_:)`); others are
/// never read. Polls every second only while an enabled feature waits for one, so a grant in System Settings starts
/// the feature without a relaunch, or while an active feature uses one, so a revocation stops it. Asks macOS for each
/// permission at most once per launch.
@MainActor
public final class PermissionMonitor {

    nonisolated public static let pollInterval: TimeInterval = 1

    // MARK: - Properties

    /// Called when a poll tick found a change. Explicit `refresh()` calls report through their return value.
    public var onChange: (() -> Void)?
    public private(set) var granted: Set<Permission> = []
    /// Granted in System Settings but usable only after a relaunch (`PermissionStatus.needsRelaunch`). Not in
    /// `granted`, so the features stay released; polling goes on in case macOS applies it after all.
    public private(set) var needsRelaunch: Set<Permission> = []

    private let service: any PermissionService
    private let timer: any RepeatingTimer
    private var tracked: Set<Permission> = []
    private var needed: Set<Permission> = []
    private var inUse: Set<Permission> = []
    private var requested: Set<Permission> = []

    // MARK: - Lifecycle

    public init(service: any PermissionService, timer: any RepeatingTimer) {
        self.service = service
        self.timer = timer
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
        let statuses = Dictionary(uniqueKeysWithValues: tracked.map { ($0, service.status($0)) })
        let nowGranted = Set(statuses.filter { $0.value == .granted }.keys)
        let nowNeedsRelaunch = Set(statuses.filter { $0.value == .needsRelaunch }.keys)
        guard nowGranted != granted || nowNeedsRelaunch != needsRelaunch else {
            return false
        }
        granted = nowGranted
        needsRelaunch = nowNeedsRelaunch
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
            service.request(permission)
        }
    }

    public func openSettings(_ permission: Permission) {
        service.openSettings(permission)
    }
}

// MARK: - Private

private extension PermissionMonitor {

    var shouldPoll: Bool {
        !needed.subtracting(granted).isEmpty || !inUse.isEmpty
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
