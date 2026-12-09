import Foundation

/// Block System Shortcuts: while the match is frontmost, turns off the symbolic hot keys of the groups the user keeps
/// checked (Mission Control, Spaces, Spotlight & Launchpad, Notification Center) so the keys reach the game instead.
///
/// Rules (`.ai/research/match-profile.md` §4 C, ADR-019, ADR-020):
/// - only hot keys that are enabled right now are turned off, and each is journaled before the call (write-ahead);
/// - a hot key whose call fails is not journaled and not retried until the match ends or the user asks;
/// - held hot keys are re-read on every reconcile and every 2 s tick: one that something turned back on is turned off
///   again, at most 3 times per 60 s for the whole match (a focus loss does not reset the budget); after that it is
///   left on, no longer counted, and a warning names the conflict until the match ends or Try Again (§4 C7);
/// - restore puts back the user's saved setting per hot key, never a blind enable: a shortcut the user switched off in
///   System Settings mid-match stays off;
/// - a failed restore stays in the journal and is retried on the next reconcile and next launch.
@MainActor
public final class SystemShortcutsFeature: Feature {

    // MARK: - Properties

    public let descriptor = SystemShortcutsMenuText.descriptor
    public var onChange: (() -> Void)?

    private let env: SystemShortcutsEnvironment
    /// Journal, termination lease, notice.
    private let setting: SystemSettingFeature<SystemShortcutsRecord>
    private var context = FeatureContext()
    /// Turned off by this app and not given back yet; mirrors the journal.
    private var disabled: Set<Int> = []
    /// Calls that failed while desired; skipped until the match ends or Try Again.
    private var failed: Set<Int> = []
    private var journalFailed = false
    /// Kept being turned back on by something else: left on until the match is not running or Try Again.
    private var overridden: Set<Int> = []
    private var reapplies = ReapplyLimiter<Int>()

    // MARK: - Lifecycle

    public init(environment: SystemShortcutsEnvironment) {
        env = environment
        setting = SystemSettingFeature(
            journal: environment.journal,
            bootSessionID: environment.bootSessionID,
            termination: environment.termination,
            logger: environment.logger,
            featureName: SystemShortcutsMenuText.descriptor.title,
        )
    }

    // MARK: - Public

    public var status: SystemShortcutsStatus {
        if !disabled.subtracting(wanted).isEmpty {
            return .restorePending
        }
        if journalFailed || !failed.isEmpty {
            return .applyFailed(count: failed.count)
        }
        if !overridden.isEmpty {
            return .conflict(count: overridden.count)
        }
        return disabled.isEmpty ? .idle : .active(count: disabled.count)
    }

    // MARK: - Feature

    public func launch(_ context: FeatureContext) {
        self.context = context
        guard let record = setting.recover() else {
            return
        }
        disabled = Set(record.disabledHotKeys)
        restore(disabled)
        if disabled.isEmpty {
            setting.show(.restoredAfterCrash)
        }
    }

    public func reconcile(_ context: FeatureContext) {
        self.context = context
        if !context.isDesired {
            forgetFailedCalls()
        }
        if context.league.match == .notRunning {
            forgetConflicts()
        }
        restore(disabled.subtracting(wanted))
        recheck()
        apply(wanted.subtracting(disabled).subtracting(failed).subtracting(overridden))
        updateTimer()
    }

    public func perform(_ command: FeatureCommand) {
        switch command {
        case .retry, .restoreNow:
            forgetFailedCalls()
            forgetConflicts()
            reconcile(context)
        case .clearNotice:
            setting.clearNotice()
        case .toggleOption(let key):
            guard let group = ShortcutGroup(rawValue: key) else {
                return
            }
            env.groups.setBlocked(!env.groups.isBlocked(group), for: group)
            reconcile(context)
        }
        onChange?()
    }

    public func presentation(for context: FeatureContext) -> FeaturePresentation {
        SystemShortcutsMenuText.presentation(
            isEnabled: context.isEnabled,
            status: status,
            notice: setting.notice,
            blockedGroups: Set(ShortcutGroup.allCases.filter(env.groups.isBlocked)),
            league: context.league,
        )
    }

    public func diagnostics() -> [String] {
        let groups = ShortcutGroup.allCases.filter(env.groups.isBlocked).map(\.rawValue)
        return [
            "\(descriptor.title): enabled \(context.isEnabled), status \(status)",
            "  groups: \(groups.joined(separator: ", "))",
            "  turned off: \(disabled.sorted()), failed: \(failed.sorted()), turned back on: \(overridden.sorted())",
        ]
    }

    public func shutdown() {
        context.isTerminating = true
        reconcile(context)
    }
}

// MARK: - Private

private extension SystemShortcutsFeature {

    enum Constants {

        static let recheckInterval: TimeInterval = 2
    }

    /// Hot keys the context and the checked groups want off now.
    var wanted: Set<Int> {
        guard context.isDesiredWhileFrontmost else {
            return []
        }
        let hotKeys = ShortcutGroup.allCases.filter(env.groups.isBlocked).flatMap(\.hotKeys)
        return Set(hotKeys).subtracting(ShortcutGroup.neverBlocked)
    }

    func forgetFailedCalls() {
        failed = []
        journalFailed = false
    }

    /// The re-apply budget and the give-up state last the whole match: a focus loss (⌘Tab) keeps both (R2V).
    func forgetConflicts() {
        overridden = []
        reapplies.reset()
    }

    /// Held hot keys something turned back on: off again within the budget, otherwise left on and reported.
    func recheck() {
        let reEnabled = disabled.intersection(wanted).filter { env.hotKeys.isEnabled($0) }
        guard !reEnabled.isEmpty else {
            return
        }
        for hotKey in reEnabled.sorted() {
            if reapplies.allow(hotKey, at: env.clock.now), (try? env.hotKeys.setEnabled(false, hotKey: hotKey)) != nil {
                env.logger.log(.info, "\(descriptor.title): hot key \(hotKey) was turned back on; off again")
                continue
            }
            disabled.remove(hotKey)
            overridden.insert(hotKey)
            env.logger.log(.error, "\(descriptor.title): hot key \(hotKey) keeps being turned back on; left on")
        }
        persist()
    }

    func tick() {
        let before = status
        recheck()
        updateTimer()
        if status != before {
            onChange?()
        }
    }

    /// Ticks only while something is held.
    func updateTimer() {
        if disabled.isEmpty {
            env.timer.stop()
        } else if !env.timer.isRunning {
            env.timer.start(every: Constants.recheckInterval) { [weak self] in
                self?.tick()
            }
        }
    }

    func apply(_ hotKeys: Set<Int>) {
        let candidates = hotKeys.filter { env.hotKeys.isEnabled($0) }
        guard !candidates.isEmpty else {
            return
        }
        guard save(disabled.union(candidates)) else {
            journalFailed = true
            return
        }
        for hotKey in candidates.sorted() {
            do {
                try env.hotKeys.setEnabled(false, hotKey: hotKey)
                disabled.insert(hotKey)
            } catch {
                failed.insert(hotKey)
                env.logger.log(.error, "\(descriptor.title): could not turn off hot key \(hotKey)")
            }
        }
        persist()
    }

    /// Gives back what the user's saved setting wants on; a hot key the user turned off stays off.
    func restore(_ hotKeys: Set<Int>) {
        guard !hotKeys.isEmpty else {
            return
        }
        for hotKey in hotKeys.sorted() {
            guard env.hotKeys.savedEnabled(hotKey), !env.hotKeys.isEnabled(hotKey) else {
                disabled.remove(hotKey)
                continue
            }
            do {
                try env.hotKeys.setEnabled(true, hotKey: hotKey)
                disabled.remove(hotKey)
            } catch {
                env.logger.log(.error, "\(descriptor.title): could not restore hot key \(hotKey)")
            }
        }
        persist()
    }

    /// Journal = `disabled`; cleared when empty. Termination stays guarded while anything is off.
    func persist() {
        if disabled.isEmpty {
            setting.clear()
        } else {
            save(disabled)
        }
        setting.setHolding(!disabled.isEmpty)
    }

    @discardableResult
    func save(_ hotKeys: Set<Int>) -> Bool {
        setting.save(SystemShortcutsRecord(bootSessionID: env.bootSessionID, disabledHotKeys: hotKeys))
    }
}
