/// The ports `RawMouseController` talks to.
@MainActor
public struct RawMouseEnvironment {

    public let devices: any PointerDeviceService
    public let game: any GameMonitor
    public let system: any SystemEvents
    public let store: any RecoveryStore
    public let clock: any WallClock
    public let timer: any RepeatingTimer
    public let logger: any LogSink

    public init(
        devices: any PointerDeviceService,
        game: any GameMonitor,
        system: any SystemEvents,
        store: any RecoveryStore,
        clock: any WallClock,
        timer: any RepeatingTimer,
        logger: any LogSink = NoopLogSink(),
    ) {
        self.devices = devices
        self.game = game
        self.system = system
        self.store = store
        self.clock = clock
        self.timer = timer
        self.logger = logger
    }
}
