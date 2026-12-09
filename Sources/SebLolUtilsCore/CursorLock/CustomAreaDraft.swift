/// What the "Custom…" dialog starts with and offers.
public struct CustomAreaDraft: Equatable, Sendable {

    public let width: Double
    public let height: Double
    /// Every connected display, in system order.
    public let displays: [LockDisplay]
    public let selectedDisplayID: String?
    public let isCentered: Bool
    /// The stored position when not centered, in points from the display's top-left corner.
    public let offsetX: Double
    public let offsetY: Double

    public init(
        width: Double,
        height: Double,
        displays: [LockDisplay],
        selectedDisplayID: String?,
        isCentered: Bool,
        offsetX: Double = 0,
        offsetY: Double = 0,
    ) {
        self.width = width
        self.height = height
        self.displays = displays
        self.selectedDisplayID = selectedDisplayID
        self.isCentered = isCentered
        self.offsetX = offsetX
        self.offsetY = offsetY
    }

    // MARK: - Public

    /// Prefilled from the area in effect (e.g. the detected game window's size and display), else 1920 × 1080 on the
    /// first display.
    public static func initial(area: LockArea?, setting: LockAreaSetting, displays: [LockDisplay]) -> Self {
        var offset: (x: Double, y: Double)?
        if case let .size(_, _, .offset(x, y)) = setting.kind {
            offset = (x, y)
        }
        return Self(
            width: area?.rect.width ?? Constants.fallbackWidth,
            height: area?.rect.height ?? Constants.fallbackHeight,
            displays: displays,
            selectedDisplayID: area?.display?.id ?? displays.first?.id,
            isCentered: offset == nil,
            offsetX: offset?.x ?? 0,
            offsetY: offset?.y ?? 0,
        )
    }

    /// "1728 × 1117 pt (3456 × 2234 px)" for the selected display's scale.
    public func sizeText(width: Double, height: Double, displayID: String?) -> String {
        let points = "\(Int(width)) × \(Int(height)) pt"
        guard let scale = displays.first(where: { $0.id == displayID })?.scale, scale != 1 else {
            return points
        }
        return points + " (\(Int(width * scale)) × \(Int(height * scale)) px)"
    }
}

// MARK: - Private

private extension CustomAreaDraft {

    enum Constants {

        static let fallbackWidth: Double = 1920
        static let fallbackHeight: Double = 1080
    }
}
