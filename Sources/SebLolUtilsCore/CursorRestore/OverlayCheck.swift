/// Whether something that may hold the keyboard floats over the game's display without being frontmost (R2V): Spotlight,
/// Raycast, Alfred, 1Password Quick Access, a visible notification banner or this app's own menu leave the game
/// frontmost and need not be under the pointer, yet would get the "A". Reads only PID, bounds, layer and alpha from the
/// window list (no Screen Recording).
public enum OverlayCheck {

    // MARK: - Public

    /// True when another process has a visible window above the normal level (layer > 0), or this app has any visible
    /// window, overlapping `display` below the menu-bar strip, unless it is permanent system UI (`SystemSurface`:
    /// menu bar, status items, a Dock away from the game, transparent or empty windows).
    public static func hasOverlay(
        on display: LockDisplay,
        windows: [WindowEntry],
        gamePID: Int32,
        ownPID: Int32,
    ) -> Bool {
        let bounds = display.bounds
        let area = ScreenRect(
            x: bounds.minX,
            y: bounds.minY + PointerPlacement.menuBarZone,
            width: bounds.width,
            height: max(0, bounds.height - PointerPlacement.menuBarZone),
        )
        let gameWindows = windows.filter { $0.pid == gamePID }.map(\.bounds)
        return windows.contains { window in
            window.pid != gamePID && (window.layer > 0 || window.pid == ownPID)
                && SystemSurface.overlaps(window.bounds, area)
                && !SystemSurface.isPermanent(window, on: display, gameWindows: gameWindows)
        }
    }
}
