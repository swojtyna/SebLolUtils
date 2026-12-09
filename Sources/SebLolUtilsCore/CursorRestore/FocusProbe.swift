/// What has the keyboard and where the pointer is, read live at the moment of the call (never a cached workspace
/// notification). Read-only: changes nothing and needs no permission.
@MainActor
public protocol FocusProbe: AnyObject {

    /// The process of the frontmost app now; nil when macOS doesn't say.
    func frontmostPID() -> Int32?
    /// The pointer now, in global top-left points; nil when macOS doesn't say.
    func pointerLocation() -> ScreenPoint?
}
