/// Reads the cursor macOS shows right now, whichever app set it. Read-only; never changes the cursor.
@MainActor
public protocol CursorProbe: AnyObject {

    /// The macOS arrow as this Mac draws it, to compare against.
    var arrowShape: CursorShape { get }

    /// The cursor on screen now; nil when macOS doesn't say.
    func currentShape() -> CursorShape?
}
