/// The workspace notification that triggered a new snapshot.
public enum WorkspaceChange: Equatable, Sendable {

    /// The app with this pid terminated; the process list may still contain it.
    case terminated(pid: Int32?)
    /// This app became active; `frontmostApplication` may not have caught up yet.
    case activated(RunningApp?)
    /// Launch, deactivation, wake: the process list is taken as it is.
    case other
}
