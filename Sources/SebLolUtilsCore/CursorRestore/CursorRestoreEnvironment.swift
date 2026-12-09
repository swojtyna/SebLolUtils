/// The ports Cursor Restore uses, bundled so the feature's init stays short.
@MainActor
public struct CursorRestoreEnvironment {

    public let probe: any CursorProbe
    public let keys: any KeyPoster
    public let buttons: any MouseButtonState
    public let clock: any WallClock
    /// Runs only while the match is frontmost and the feature watches.
    public let timer: any RepeatingTimer
    public let logger: any LogSink

    public init(
        probe: any CursorProbe,
        keys: any KeyPoster,
        buttons: any MouseButtonState,
        clock: any WallClock,
        timer: any RepeatingTimer,
        logger: any LogSink,
    ) {
        self.probe = probe
        self.keys = keys
        self.buttons = buttons
        self.clock = clock
        self.timer = timer
        self.logger = logger
    }
}
