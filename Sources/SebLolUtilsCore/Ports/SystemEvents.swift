@MainActor
public protocol SystemEvents: AnyObject {

    var onEvent: ((SystemEvent) -> Void)? { get set }
    var bootSessionID: String { get }

    /// For conflict hints only.
    func runningBundleIDs() -> Set<String>
}
