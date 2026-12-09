/// Ports of Block System Shortcuts, built by its assembly in the app target.
@MainActor
public struct SystemShortcutsEnvironment {

    let hotKeys: any SymbolicHotKeyService
    let groups: any ShortcutGroupStore
    let journal: any Journal<SystemShortcutsRecord>
    let bootSessionID: String
    /// A lease of the app's `TerminationLeases`.
    let termination: any TerminationGuard
    let logger: any LogSink
    /// Times re-applies (at most 3 per hot key in 60 s).
    let clock: any WallClock
    /// Re-checks held hot keys while any is off.
    let timer: any RepeatingTimer

    public init(
        hotKeys: any SymbolicHotKeyService,
        groups: any ShortcutGroupStore,
        journal: any Journal<SystemShortcutsRecord>,
        bootSessionID: String,
        termination: any TerminationGuard,
        logger: any LogSink,
        clock: any WallClock,
        timer: any RepeatingTimer,
    ) {
        self.hotKeys = hotKeys
        self.groups = groups
        self.journal = journal
        self.bootSessionID = bootSessionID
        self.termination = termination
        self.logger = logger
        self.clock = clock
        self.timer = timer
    }
}
