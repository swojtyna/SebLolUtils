/// One consumer's view of `SystemEventsFanout`: its own `onEvent`, everything else read from the real source.
@MainActor
final class SystemEventsChild: SystemEvents {

    var onEvent: ((SystemEvent) -> Void)?
    private let source: any SystemEvents

    var bootSessionID: String {
        source.bootSessionID
    }

    init(source: any SystemEvents) {
        self.source = source
    }

    func runningBundleIDs() -> Set<String> {
        source.runningBundleIDs()
    }
}
