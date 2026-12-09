/// Always-present system UI that never takes the keyboard from the game, so `OverlayCheck` must not wait for it.
/// Classified by window level and geometry, not by owner name: owner names are localized (Control Center lists as
/// "Centrum sterowania" on a Polish Mac) and reading them is not needed.
///
/// Window-list shapes seen on a real Mac (layer > 0, on screen): the menu bar (layer 24, owner Window Server,
/// full display width × 30 pt at the top), status items (layer 25, Control Center and every app incl. this one,
/// ~30–120 × 30 pt at the top). An auto-hidden Dock is not listed, or sits off the display.
public enum SystemSurface {

    /// `kCGDockWindowLevel`.
    public static let dockLayer = 20
    /// `kCGMainMenuWindowLevel` (menu bar) through `kCGStatusWindowLevel` (status items).
    public static let menuBarLayers = 24...25

    // MARK: - Public

    /// - Parameter gameWindows: bounds of the game's windows; a Dock that covers none of them is harmless.
    public static func isPermanent(_ window: WindowEntry, on display: LockDisplay, gameWindows: [ScreenRect]) -> Bool {
        if window.alpha <= 0 || window.bounds.width <= 0 || window.bounds.height <= 0 {
            return true
        }
        if menuBarLayers.contains(window.layer) {
            return window.bounds.maxY <= display.bounds.minY + PointerPlacement.menuBarZone
        }
        if window.layer == dockLayer {
            return !gameWindows.contains { overlaps($0, window.bounds) }
        }
        return false
    }

    /// Positive-area intersection.
    public static func overlaps(_ lhs: ScreenRect, _ rhs: ScreenRect) -> Bool {
        min(lhs.maxX, rhs.maxX) > max(lhs.minX, rhs.minX) && min(lhs.maxY, rhs.maxY) > max(lhs.minY, rhs.minY)
    }
}
