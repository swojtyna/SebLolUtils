// Derived from heyitaki/cataclysm JailMath.swift (`Clamp`), MIT License, Copyright (c) 2026 aki.
// Full notice: THIRD_PARTY_NOTICES.md.

import Foundation

/// The area the cursor must stay in: a rect (global top-left coordinates, both edges inclusive) whose corners may be
/// rounded like a macOS window's, so a corrected cursor never sits over the desktop behind a window corner.
public struct LockClamp: Equatable, Sendable {

    public let rect: ScreenRect
    public let topRadius: Double
    public let bottomRadius: Double

    // MARK: - Lifecycle

    /// The top arc is shrunk by the title bar the rect already excludes: that smaller circle is internally tangent to
    /// the real one, so it can only hold the cursor further inside the window.
    public init(rect: ScreenRect, titleBar: Double = 0, cornerRadius: Double = 0) {
        let cap = min(rect.width, rect.height) / 2
        self.rect = rect
        topRadius = min(max(0, cornerRadius - titleBar), cap)
        bottomRadius = min(cornerRadius, cap)
    }

    // MARK: - Public

    /// The same corner rounding on another rect (radii capped to its half side).
    public func with(rect newRect: ScreenRect) -> Self {
        Self(rect: newRect, topRadius: topRadius, bottomRadius: bottomRadius)
    }

    /// nil while `point` is inside; otherwise the nearest point inside. The only call the event-tap thread makes.
    public func correction(for point: ScreenPoint) -> ScreenPoint? {
        let inside = clamped(point)
        return inside == point ? nil : inside
    }

    /// Rect clamp, then projection onto a rounded corner's arc (to whole points, to nearest: rounding inward would
    /// leave a step between a point just inside the arc and its projection, so a hand crossing there twitches).
    public func clamped(_ point: ScreenPoint) -> ScreenPoint {
        let clampedPoint = ScreenPoint(
            x: min(max(point.x, rect.minX), rect.maxX),
            y: min(max(point.y, rect.minY), rect.maxY),
        )
        return projectedOntoCorner(clampedPoint)
    }
}

// MARK: - Private

private extension LockClamp {

    init(rect: ScreenRect, topRadius: Double, bottomRadius: Double) {
        let cap = min(rect.width, rect.height) / 2
        self.rect = rect
        self.topRadius = min(topRadius, cap)
        self.bottomRadius = min(bottomRadius, cap)
    }

    func projectedOntoCorner(_ clampedPoint: ScreenPoint) -> ScreenPoint {
        let isTop = clampedPoint.y < rect.midY
        let radius = isTop ? topRadius : bottomRadius
        guard radius > 0 else {
            return clampedPoint
        }
        let isLeft = clampedPoint.x < rect.midX
        let centerX = isLeft ? rect.minX + radius : rect.maxX - radius
        let centerY = isTop ? rect.minY + radius : rect.maxY - radius
        let deltaX = clampedPoint.x - centerX
        let deltaY = clampedPoint.y - centerY
        // Only the quadrant beyond both arc centres is corner; elsewhere the rect clamp already holds.
        guard isLeft == (deltaX < 0), isTop == (deltaY < 0) else {
            return clampedPoint
        }
        let distance = hypot(deltaX, deltaY)
        guard distance > radius else {
            return clampedPoint
        }
        let scale = radius / distance
        return ScreenPoint(x: (centerX + deltaX * scale).rounded(), y: (centerY + deltaY * scale).rounded())
    }
}
