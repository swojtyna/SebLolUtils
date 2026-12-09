/// The ports `RawMouseController` talks to.
@MainActor
public struct RawMouseEnvironment {

    public let devices: any PointerDeviceService
    public let game: any GameMonitor
    public let system: any SystemEvents
    /// `raw-mouse-recovery.json` in production (`RawMouseJournal.fileName`).
    public let journal: any Journal<RecoveryRecord>
    public let clock: any WallClock
    public let timer: any RepeatingTimer
    public let termination: any TerminationGuard
    public let logger: any LogSink

    public init(
        devices: any PointerDeviceService,
        game: any GameMonitor,
        system: any SystemEvents,
        journal: any Journal<RecoveryRecord>,
        clock: any WallClock,
        timer: any RepeatingTimer,
        termination: any TerminationGuard,
        logger: any LogSink = NoopLogSink(),
    ) {
        self.devices = devices
        self.game = game
        self.system = system
        self.journal = journal
        self.clock = clock
        self.timer = timer
        self.termination = termination
        self.logger = logger
    }
}
