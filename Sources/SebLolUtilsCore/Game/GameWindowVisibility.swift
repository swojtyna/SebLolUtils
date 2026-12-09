/// Whether the match client shows anything on screen. macOS keeps a minimized or ⌘Tabbed-away fullscreen exclusive
/// GameClient frontmost and active, so "frontmost" alone is not enough: measured, a visible match has two
/// display-sized windows at shielding layers (fullscreen exclusive) or one layer-0 window (windowed, borderless), and
/// none on screen while minimized or away. Any layer counts; tiny, empty or fully transparent windows do not.
public enum GameWindowVisibility {

    /// Shorter sides are helper or placeholder windows, not the game (smallest League window is 1024 × 768).
    public static let minimumSide: Double = 200

    /// `windows` is the on-screen window list (any owner); only `pid`'s windows count.
    public static func hasVisibleWindow(_ windows: [WindowEntry], pid: Int32?) -> Bool {
        guard let pid else {
            return false
        }
        return windows.contains { window in
            window.pid == pid && window.alpha > 0 && window.bounds.width >= minimumSide
                && window.bounds.height >= minimumSide
        }
    }
}
