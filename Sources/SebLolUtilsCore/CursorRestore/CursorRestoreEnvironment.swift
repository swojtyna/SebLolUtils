/// The ports Cursor Restore uses, bundled so the feature's init stays short.
@MainActor
public struct CursorRestoreEnvironment {

    public let probe: any CursorProbe
    public let keys: any KeyPoster
    public let buttons: any MouseButtonState
    /// The game's process, its window and the displays (the same read-only source as Cursor Lock).
    public let windows: any GameWindowSource
    public let focus: any FocusProbe
    public let clock: any WallClock
    /// Runs only while the match is frontmost and the feature watches.
    public let timer: any RepeatingTimer
    public let logger: any LogSink

    public init(
        probe: any CursorProbe,
        keys: any KeyPoster,
        buttons: any MouseButtonState,
        windows: any GameWindowSource,
        focus: any FocusProbe,
        clock: any WallClock,
        timer: any RepeatingTimer,
        logger: any LogSink,
    ) {
        self.probe = probe
        self.keys = keys
        self.buttons = buttons
        self.windows = windows
        self.focus = focus
        self.clock = clock
        self.timer = timer
        self.logger = logger
    }
}
