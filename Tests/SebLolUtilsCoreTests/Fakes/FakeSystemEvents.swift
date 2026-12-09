import SebLolUtilsCore

final class FakeSystemEvents: SystemEvents {

    var onEvent: ((SystemEvent) -> Void)?
    var bootSessionID: String
    var bundleIDs: Set<String>

    init(bootSessionID: String = "boot-1", bundleIDs: Set<String> = []) {
        self.bootSessionID = bootSessionID
        self.bundleIDs = bundleIDs
    }

    func runningBundleIDs() -> Set<String> {
        bundleIDs
    }

    func emit(_ event: SystemEvent) {
        onEvent?(event)
    }
}
