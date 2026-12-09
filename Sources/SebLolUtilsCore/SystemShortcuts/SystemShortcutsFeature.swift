/// Block System Shortcuts: while the match is frontmost, turns off the symbolic hot keys of the groups the user keeps
/// checked (Mission Control, Spaces, Spotlight & Launchpad, Notification Center) so the keys reach the game instead.
///
/// Rules (`.ai/research/match-profile.md` §4 C, ADR-019, ADR-020):
/// - only hot keys that are enabled right now are turned off, and each is journaled before the call (write-ahead);
/// - a hot key whose call fails is not journaled and not retried until the match ends or the user asks;
/// - restore puts back the user's saved setting per hot key, never a blind enable: a shortcut the user switched off in
///   System Settings mid-match stays off;
/// - a failed restore stays in the journal and is retried on the next reconcile and next launch.
@MainActor
public final class SystemShortcutsFeature: Feature {

    // MARK: - Properties

    public let descriptor = SystemShortcutsMenuText.descriptor
    public var onChange: (() -> Void)?

    private let env: SystemShortcutsEnvironment
    private var context = FeatureContext()
    /// Turned off by this app and not given back yet; mirrors the journal.
    private var disabled: Set<Int> = []
    /// Calls that failed while desired; skipped until the match ends or Try Again.
    private var failed: Set<Int> = []
    private var journalFailed = false
    private var notice: SystemShortcutsNotice?
    private var isTerminationAllowed = true

    // MARK: - Lifecycle

    public init(environment: SystemShortcutsEnvironment) {
        env = environment
    }

    // MARK: - Public

    public var status: SystemShortcutsStatus {
        if !disabled.subtracting(wanted).isEmpty {
            return .restorePending
        }
        if journalFailed || !failed.isEmpty {
            return .applyFailed(count: failed.count)
        }
        return disabled.isEmpty ? .idle : .active(count: disabled.count)
    }

    // MARK: - Feature

    public func launch(_ context: FeatureContext) {
        self.context = context
        let recovery = JournalRecovery(
            journal: env.journal,
            bootSessionID: env.bootSessionID,
            logger: env.logger,
            featureName: descriptor.title,
        )
        switch recovery.load() {
        case .nothing:
            break
        case .corruptMovedAside:
            notice = .corruptRecordMovedAside
        case .restore(let record):
            disabled = Set(record.disabledHotKeys)
            restore(disabled)
            notice = disabled.isEmpty ? .restoredAfterCrash : nil
        }
    }

    public func reconcile(_ context: FeatureContext) {
        self.context = context
        if !context.isDesired {
            failed = []
            journalFailed = false
        }
        restore(disabled.subtracting(wanted))
        apply(wanted.subtracting(disabled).subtracting(failed))
    }

    public func perform(_ command: FeatureCommand) {
        switch command {
        case .retry, .restoreNow:
            failed = []
            journalFailed = false
            reconcile(context)
        case .clearNotice:
            notice = nil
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
            notice: notice,
            blockedGroups: Set(ShortcutGroup.allCases.filter(env.groups.isBlocked)),
            league: context.league,
        )
    }

    public func diagnostics() -> [String] {
        let groups = ShortcutGroup.allCases.filter(env.groups.isBlocked).map(\.rawValue)
        return [
            "\(descriptor.title): enabled \(context.isEnabled), status \(status)",
            "  groups: \(groups.joined(separator: ", "))",
            "  turned off: \(disabled.sorted()), failed: \(failed.sorted())",
        ]
    }

    public func shutdown() {
        context.isTerminating = true
        reconcile(context)
    }
}

// MARK: - Private

private extension SystemShortcutsFeature {

    /// Hot keys the context and the checked groups want off now.
    var wanted: Set<Int> {
        guard context.isDesiredWhileFrontmost else {
            return []
        }
        let hotKeys = ShortcutGroup.allCases.filter(env.groups.isBlocked).flatMap(\.hotKeys)
        return Set(hotKeys).subtracting(ShortcutGroup.neverBlocked)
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
            do {
                try env.journal.clear()
            } catch {
                env.logger.log(.error, "\(descriptor.title): could not clear the journal")
            }
        } else {
            save(disabled)
        }
        if isTerminationAllowed != disabled.isEmpty {
            isTerminationAllowed = disabled.isEmpty
            env.termination.setSuddenTerminationAllowed(isTerminationAllowed)
        }
    }

    @discardableResult
    func save(_ hotKeys: Set<Int>) -> Bool {
        do {
            try env.journal.save(SystemShortcutsRecord(bootSessionID: env.bootSessionID, disabledHotKeys: hotKeys))
            return true
        } catch {
            env.logger.log(.error, "\(descriptor.title): could not save the journal")
            return false
        }
    }
}
