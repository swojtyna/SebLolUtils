/// Turns the setting, the detected window and the displays into the lock area. nil = nothing to lock to yet (no
/// game window while the area follows the game's display, or no display at all).
public enum LockAreaResolver {

    public static func resolve(
        _ setting: LockAreaSetting,
        window: DetectedWindow?,
        displays: [LockDisplay],
    ) -> LockArea? {
        if case .gameWindow = setting.kind {
            return window.flatMap { windowArea($0, displays: displays) }
        }
        guard let display = targetDisplay(setting, window: window, displays: displays) else {
            return nil
        }
        switch setting.kind {
        case .gameWindow, .wholeDisplay:
            return LockGeometry.wholeArea(display.bounds).map {
                LockArea(source: .wholeDisplay, rect: display.bounds, clamp: $0, display: display)
            }
        case let .size(width, height, anchor):
            return sizedArea(width: width, height: height, anchor: anchor, on: display)
        }
    }

    /// The display containing `point`, else the first (main) one.
    public static func display(containing point: ScreenPoint, in displays: [LockDisplay]) -> LockDisplay? {
        displays.first { $0.bounds.contains(point) } ?? displays.first
    }
}

// MARK: - Private

private extension LockAreaResolver {

    static func windowArea(_ window: DetectedWindow, displays: [LockDisplay]) -> LockArea? {
        window.clamp.map {
            LockArea(
                source: .gameWindow(window.mode),
                rect: window.frame,
                clamp: $0,
                display: display(containing: window.frame.center, in: displays),
            )
        }
    }

    /// The stored display, else the game's display. Without a stored display the game window must be known: guessing
    /// the main display would pull the cursor off the game on a two-display setup.
    static func targetDisplay(
        _ setting: LockAreaSetting,
        window: DetectedWindow?,
        displays: [LockDisplay],
    ) -> LockDisplay? {
        if let id = setting.displayID, let stored = displays.first(where: { $0.id == id }) {
            return stored
        }
        return window.flatMap { display(containing: $0.frame.center, in: displays) }
    }

    /// Centered (whole points), or the offset moved back inside the display.
    static func origin(width: Double, height: Double, anchor: LockAnchor, in bounds: ScreenRect) -> ScreenPoint {
        switch anchor {
        case .centered:
            ScreenPoint(x: (bounds.midX - width / 2).rounded(), y: (bounds.midY - height / 2).rounded())
        case let .offset(x, y):
            ScreenPoint(
                x: min(max(bounds.minX + x, bounds.minX), bounds.maxX - width),
                y: min(max(bounds.minY + y, bounds.minY), bounds.maxY - height),
            )
        }
    }

    static func sizedArea(width: Double, height: Double, anchor: LockAnchor, on display: LockDisplay) -> LockArea? {
        let fittedWidth = min(width, display.bounds.width)
        let fittedHeight = min(height, display.bounds.height)
        let origin = origin(width: fittedWidth, height: fittedHeight, anchor: anchor, in: display.bounds)
        let rect = ScreenRect(x: origin.x, y: origin.y, width: fittedWidth, height: fittedHeight)
        return LockGeometry.wholeArea(rect).map {
            LockArea(
                source: .size(anchor),
                rect: rect,
                clamp: $0,
                display: display,
                isClampedToDisplay: fittedWidth < width || fittedHeight < height,
            )
        }
    }
}
