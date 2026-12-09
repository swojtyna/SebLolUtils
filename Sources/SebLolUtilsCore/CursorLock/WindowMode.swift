/// How the game window is shown, which decides the clamp's shape.
public enum WindowMode: Equatable, Sendable {

    /// macOS draws the chrome: the clamp cuts off the title bar and follows the rounded corners.
    case windowed
    /// A bare window (League's borderless mode, window level 1000): plain rect.
    case borderless
    /// A bare window exactly covering a display (exclusive or native fullscreen): the whole display. The edge guard
    /// never fights the game's own capture, because it only warps a cursor that is already outside.
    case displaySized
}
