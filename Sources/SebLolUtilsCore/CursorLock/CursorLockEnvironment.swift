/// Cursor Lock's ports, built by the app's `CursorLockAssembly`.
@MainActor
public struct CursorLockEnvironment {

    public let tap: any EdgeGuardTap
    public let windows: any GameWindowSource
    public let cursor: any CursorPosition
    public let store: any LockAreaStore
    public let prompt: any CustomAreaPrompt
    /// Window poll while locked or looking for the window.
    public let timer: any RepeatingTimer
    public let logger: any LogSink

    public init(
        tap: any EdgeGuardTap,
        windows: any GameWindowSource,
        cursor: any CursorPosition,
        store: any LockAreaStore,
        prompt: any CustomAreaPrompt,
        timer: any RepeatingTimer,
        logger: any LogSink = NoopLogSink(),
    ) {
        self.tap = tap
        self.windows = windows
        self.cursor = cursor
        self.store = store
        self.prompt = prompt
        self.timer = timer
        self.logger = logger
    }
}
