/// The window server's view of the game window and the displays. Never reads the game's files or memory.
@MainActor
public protocol GameWindowSource: AnyObject {

    /// Display connected, removed, moved or resized. Delivered on the main thread.
    var onDisplaysChanged: (() -> Void)? { get set }

    /// The match client's process, if running.
    func gamePID() -> Int32?
    /// On-screen windows, front to back.
    func windows() -> [WindowEntry]
    func displays() -> [LockDisplay]
}
