/// The game window found in the window list.
public struct DetectedWindow: Equatable, Sendable {

    public let frame: ScreenRect
    public let mode: WindowMode

    public init(frame: ScreenRect, mode: WindowMode) {
        self.frame = frame
        self.mode = mode
    }

    // MARK: - Public

    public var clamp: LockClamp? {
        LockGeometry.clamp(mode: mode, frame: frame, cornerRadius: LockGeometry.windowCornerRadius)
    }
}
