/// What the user confirmed in the "Custom…" dialog.
public struct CustomAreaRequest: Equatable, Sendable {

    public let size: CustomAreaSize
    public let displayID: String?
    public let anchor: LockAnchor

    public init(size: CustomAreaSize, displayID: String?, anchor: LockAnchor) {
        self.size = size
        self.displayID = displayID
        self.anchor = anchor
    }
}
