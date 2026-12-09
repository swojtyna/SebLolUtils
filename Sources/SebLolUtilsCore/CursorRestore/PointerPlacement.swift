/// Whether the pointer is over the game window, so that an arrow there can only be the cursor bug (R2 P1, S-M1). The
/// arrow is the right cursor on the revealed menu bar, on another display, on the desktop, over another app's window
/// or over a non-activating overlay (Spotlight, Raycast, 1Password, this app's menu): none of those count.
public enum PointerPlacement {

    /// Top strip of every display where the menu bar is revealed in fullscreen (a notched menu bar is ~38 pt).
    public static let menuBarZone = 40.0

    // MARK: - Public

    /// - Parameters:
    ///   - windows: on-screen windows, front to back, as the window server lists them.
    ///   - gamePID: the match client's process.
    public static func isOverGame(
        _ point: ScreenPoint,
        windows: [WindowEntry],
        gamePID: Int32?,
        displays: [LockDisplay],
    ) -> Bool {
        guard let gamePID, let display = displays.first(where: { $0.bounds.contains(point) }),
              point.y > display.bounds.minY + menuBarZone
        else {
            return false
        }
        let topmost = windows.first { $0.alpha > 0 && $0.bounds.contains(point) }
        return topmost?.pid == gamePID
    }
}
