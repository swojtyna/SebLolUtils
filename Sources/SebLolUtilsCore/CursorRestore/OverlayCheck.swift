/// Whether something that may hold the keyboard floats over the game's display without being frontmost (R2V): Spotlight,
/// Raycast, 1Password Quick Access or this app's own menu leave the game frontmost and need not be under the pointer,
/// yet would get the "A". Reads only PID, bounds, layer and alpha from the window list (no Screen Recording).
public enum OverlayCheck {

    // MARK: - Public

    /// True when another process has a visible window above the normal level (layer > 0), or this app has any visible
    /// window, overlapping `display` below the menu-bar strip. Menu bar items (status items, the menu bar itself) sit
    /// inside the strip and do not count; neither do windows parked off the display (a hidden Dock).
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
        return windows.contains { window in
            window.pid != gamePID && window.alpha > 0 && (window.layer > 0 || window.pid == ownPID)
                && overlaps(window.bounds, area)
        }
    }
}

// MARK: - Private

private extension OverlayCheck {

    static func overlaps(_ lhs: ScreenRect, _ rhs: ScreenRect) -> Bool {
        min(lhs.maxX, rhs.maxX) > max(lhs.minX, rhs.minX) && min(lhs.maxY, rhs.maxY) > max(lhs.minY, rhs.minY)
    }
}
