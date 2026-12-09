/// The pointer as the user's session sees it.
@MainActor
public protocol CursorPosition: AnyObject {

    var isLeftButtonDown: Bool { get }
    var location: ScreenPoint? { get }

    /// Moves the cursor without generating an event, then keeps it attached to the mouse.
    func warp(to point: ScreenPoint)
}
