/// A rect in global screen coordinates (see `ScreenPoint`).
public struct ScreenRect: Equatable, Sendable {

    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    // MARK: - Public

    public var minX: Double {
        x
    }

    public var minY: Double {
        y
    }

    public var maxX: Double {
        x + width
    }

    public var maxY: Double {
        y + height
    }

    public var midX: Double {
        x + width / 2
    }

    public var midY: Double {
        y + height / 2
    }

    public var center: ScreenPoint {
        ScreenPoint(x: midX, y: midY)
    }

    public var area: Double {
        width * height
    }

    /// Edges inclusive.
    public func contains(_ point: ScreenPoint) -> Bool {
        point.x >= minX && point.x <= maxX && point.y >= minY && point.y <= maxY
    }

    /// nil when nothing is left (a side shorter than twice the inset).
    public func inset(by amount: Double) -> Self? {
        let inner = Self(x: x + amount, y: y + amount, width: width - 2 * amount, height: height - 2 * amount)
        return inner.width > 0 && inner.height > 0 ? inner : nil
    }
}
