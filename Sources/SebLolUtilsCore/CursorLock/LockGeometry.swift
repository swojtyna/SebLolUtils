// Derived from heyitaki/cataclysm JailMath.swift (`jailClamp`, `inferredTitleBarHeight`, `shouldDeferEngage`),
// MIT License, Copyright (c) 2026 aki. Full notice: THIRD_PARTY_NOTICES.md.

/// Pure geometry of the lock area: the clamp for a game window, the title-bar inference, the deferred engage.
public enum LockGeometry {

    /// Corner radius of a standard macOS window, in points.
    public static let windowCornerRadius: Double = 18
    /// Smallest window side that counts as the game window (rejects tooltips, splash and chrome windows), and the
    /// smallest custom area side.
    public static let minimumSide: Double = 200

    // MARK: - Public

    /// The clamp for a game window frame. nil once the 1 pt inset leaves nothing.
    public static func clamp(mode: WindowMode, frame: ScreenRect, cornerRadius: Double) -> LockClamp? {
        switch mode {
        case .displaySized:
            return wholeArea(frame)
        case .windowed, .borderless:
            let isWindowed = mode == .windowed
            let titleBar = isWindowed ? inferredTitleBarHeight(frame: frame) : 0
            let height = frame.height - titleBar
            let rect = ScreenRect(x: frame.x, y: frame.y + titleBar, width: frame.width, height: height)
            guard let inner = rect.inset(by: Constants.inset) else {
                return nil
            }
            return LockClamp(rect: inner, titleBar: titleBar, cornerRadius: isWindowed ? cornerRadius : 0)
        }
    }

    /// A clamp covering `area` up to its last point (a display's bounds end one point past its last pixel row).
    public static func wholeArea(_ area: ScreenRect) -> LockClamp? {
        guard area.width > 1, area.height > 1 else {
            return nil
        }
        return LockClamp(rect: ScreenRect(x: area.minX, y: area.minY, width: area.width - 1, height: area.height - 1))
    }

    /// Without Accessibility the title bar is the height left over above a common game aspect ratio; 16…45 pt spans
    /// the standard macOS title bars. 0 when no ratio fits.
    public static func inferredTitleBarHeight(frame: ScreenRect) -> Double {
        for ratio in Constants.contentRatios {
            let titleBar = frame.height - frame.width * ratio
            if titleBar >= Constants.titleBarRange.lowerBound, titleBar <= Constants.titleBarRange.upperBound {
                return titleBar
            }
        }
        return 0
    }

    /// A press on the title bar of the not-yet-locked game window activates the game; locking mid-press would warp
    /// the cursor and kill the drag. A press held outside the clamp defers locking until the release; once deferred,
    /// only the release ends it.
    public static func shouldDefer(
        isDeferred: Bool,
        isButtonDown: Bool,
        cursor: ScreenPoint,
        clamp: LockClamp,
    ) -> Bool {
        isButtonDown && (isDeferred || clamp.correction(for: cursor) != nil)
    }
}

// MARK: - Private

private extension LockGeometry {

    enum Constants {

        static let inset: Double = 1
        static let contentRatios: [Double] = [9.0 / 16.0, 10.0 / 16.0, 3.0 / 4.0, 4.0 / 5.0]
        static let titleBarRange: ClosedRange<Double> = 16...45
    }
}
