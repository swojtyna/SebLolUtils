/// The lock area in effect right now.
public struct LockArea: Equatable, Sendable {

    public let source: LockAreaSource
    /// The area itself (window frame, display bounds or the sized rect).
    public let rect: ScreenRect
    /// What the cursor is held in (inset, title bar cut off, rounded corners).
    public let clamp: LockClamp
    /// The display the area is on.
    public let display: LockDisplay?
    /// A fixed size was larger than its display and got shrunk for now (the setting keeps the size).
    public let isClampedToDisplay: Bool

    public init(
        source: LockAreaSource,
        rect: ScreenRect,
        clamp: LockClamp,
        display: LockDisplay?,
        isClampedToDisplay: Bool = false,
    ) {
        self.source = source
        self.rect = rect
        self.clamp = clamp
        self.display = display
        self.isClampedToDisplay = isClampedToDisplay
    }
}
