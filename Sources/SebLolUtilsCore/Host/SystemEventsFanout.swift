/// `SystemEvents` has one `onEvent` slot. The fan-out takes that slot on the real source and hands each consumer
/// (the feature host, each feature) its own child that hears every event, in the order the children were made.
/// The source keeps the fan-out alive, so callers only need to keep the children.
@MainActor
public final class SystemEventsFanout {

    // MARK: - Properties

    private let source: any SystemEvents
    private var children: [SystemEventsChild] = []

    // MARK: - Lifecycle

    public init(source: any SystemEvents) {
        self.source = source
        source.onEvent = { event in self.broadcast(event) }
    }

    // MARK: - Public

    /// The source's boot session, for features that only stamp it into a journal (no child needed).
    public var bootSessionID: String {
        source.bootSessionID
    }

    public func child() -> any SystemEvents {
        let child = SystemEventsChild(source: source)
        children.append(child)
        return child
    }
}

// MARK: - Private

private extension SystemEventsFanout {

    func broadcast(_ event: SystemEvent) {
        children.forEach { $0.onEvent?(event) }
    }
}
