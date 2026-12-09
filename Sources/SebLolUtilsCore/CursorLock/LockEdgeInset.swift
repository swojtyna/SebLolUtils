/// ADR-023, opt-in: keeps the cursor 2 pt off the display's top edge and off edges shared with another display,
/// which avoids the game's cursor bug trigger there but disables edge camera pan on those edges. Free edges (no
/// neighbouring display) keep edge pan.
public enum LockEdgeInset {

    public static let amount: Double = 2

    // MARK: - Public

    /// `clamp` with each affected edge pulled in to `amount` points from the display edge; edges already further in
    /// and corner rounding are kept.
    public static func apply(to clamp: LockClamp, on display: LockDisplay, displays: [LockDisplay]) -> LockClamp {
        let bounds = display.bounds
        let others = displays.filter { $0.id != display.id }.map(\.bounds)
        var minX = clamp.rect.minX
        var minY = max(clamp.rect.minY, bounds.minY + amount)
        var maxX = clamp.rect.maxX
        var maxY = clamp.rect.maxY
        if others.contains(where: { $0.maxX == bounds.minX && overlapsVertically($0, bounds) }) {
            minX = max(minX, bounds.minX + amount)
        }
        if others.contains(where: { $0.minX == bounds.maxX && overlapsVertically($0, bounds) }) {
            maxX = min(maxX, lastPoint(bounds.maxX) - amount)
        }
        if others.contains(where: { $0.minY == bounds.maxY && overlapsHorizontally($0, bounds) }) {
            maxY = min(maxY, lastPoint(bounds.maxY) - amount)
        }
        minY = min(minY, maxY)
        minX = min(minX, maxX)
        let rect = ScreenRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        return rect == clamp.rect ? clamp : clamp.with(rect: rect)
    }
}

// MARK: - Private

private extension LockEdgeInset {

    /// A display's last point is one short of its max edge (see `LockGeometry.wholeArea`).
    static func lastPoint(_ maxEdge: Double) -> Double {
        maxEdge - 1
    }

    static func overlapsVertically(_ lhs: ScreenRect, _ rhs: ScreenRect) -> Bool {
        lhs.minY < rhs.maxY && lhs.maxY > rhs.minY
    }

    static func overlapsHorizontally(_ lhs: ScreenRect, _ rhs: ScreenRect) -> Bool {
        lhs.minX < rhs.maxX && lhs.maxX > rhs.minX
    }
}
