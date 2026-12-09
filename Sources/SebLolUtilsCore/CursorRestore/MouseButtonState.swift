/// Whether the user holds a mouse button right now.
@MainActor
public protocol MouseButtonState: AnyObject {

    var isAnyButtonDown: Bool { get }
}
