/// Public process metadata and the window server's on-screen list, read on demand. No permission needed: window
/// names are never read.
@MainActor
public protocol LeagueProcessSource: AnyObject {

    func runningApps() -> [RunningApp]
    func frontmostApp() -> RunningApp?
    /// On-screen windows of every app, front to back (pid, bounds, layer, alpha only).
    func onScreenWindows() -> [WindowEntry]
}
