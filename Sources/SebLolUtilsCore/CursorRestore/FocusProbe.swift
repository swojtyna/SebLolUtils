/// What has the keyboard and where the pointer is, read live at the moment of the call (never a cached workspace
/// notification). Read-only: changes nothing and needs no permission.
@MainActor
public protocol FocusProbe: AnyObject {

    /// This app's own process (its menus and windows never let a key through to the game).
    var ownPID: Int32 { get }

    /// The process of the frontmost app now; nil when macOS doesn't say.
    func frontmostPID() -> Int32?
    /// The pointer now, in global top-left points; nil when macOS doesn't say.
    func pointerLocation() -> ScreenPoint?
    /// A menu of this app (the status menu or one of its submenus) is open now.
    func isOwnMenuOpen() -> Bool
}
