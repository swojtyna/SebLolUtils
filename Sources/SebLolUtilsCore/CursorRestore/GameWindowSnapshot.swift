import Foundation

/// The window server's view Cursor Restore last read: the game's process, the on-screen windows (front to back) and
/// the displays. Kept for `CursorRestoreFeature.windowRefreshInterval` so the 4 Hz poll does not list every window.
public struct GameWindowSnapshot: Equatable, Sendable {

    public let gamePID: Int32?
    public let windows: [WindowEntry]
    public let displays: [LockDisplay]
    public let takenAt: Date

    public init(gamePID: Int32?, windows: [WindowEntry], displays: [LockDisplay], takenAt: Date) {
        self.gamePID = gamePID
        self.windows = windows
        self.displays = displays
        self.takenAt = takenAt
    }
}
