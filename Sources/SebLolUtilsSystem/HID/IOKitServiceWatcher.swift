import Dispatch
import IOKit

/// Calls `onChange` on the main queue whenever an IOKit service of `className` appears or terminates.
/// Public API only (`IOServiceAddMatchingNotification`). It says *that* something changed, not what: the owner
/// re-enumerates and diffs. Returns nil when IOKit refuses the notification port, so the owner can fall back to polling.
nonisolated final class IOKitServiceWatcher {

    // MARK: - Properties

    private let port: IONotificationPortRef
    private let onChange: @MainActor () -> Void
    private var iterators: [io_iterator_t] = []

    // MARK: - Lifecycle

    init?(className: String, onChange: @escaping @MainActor () -> Void) {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return nil }
        self.port = port
        self.onChange = onChange
        IONotificationPortSetDispatchQueue(port, DispatchQueue.main)
        guard
            arm(kIOFirstMatchNotification, className: className),
            arm(kIOTerminatedNotification, className: className)
        else { return nil }
    }

    deinit {
        iterators.forEach { IOObjectRelease($0) }
        IONotificationPortDestroy(port)
    }
}

// MARK: - Private

nonisolated private extension IOKitServiceWatcher {

    func arm(_ type: String, className: String) -> Bool {
        var iterator: io_iterator_t = 0
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        let result = IOServiceAddMatchingNotification(
            port,
            type,
            IOServiceMatching(className),
            { refcon, iterator in
                IOKitServiceWatcher.drain(iterator)
                guard let refcon else { return }
                let onChange = Unmanaged<IOKitServiceWatcher>.fromOpaque(refcon).takeUnretainedValue().onChange
                MainActor.assumeIsolated { onChange() }
            },
            refcon,
            &iterator,
        )
        guard result == KERN_SUCCESS else { return false }
        iterators.append(iterator)
        // The notification is armed only after the iterator has been emptied once.
        Self.drain(iterator)
        return true
    }

    static func drain(_ iterator: io_iterator_t) {
        var service = IOIteratorNext(iterator)
        while service != 0 {
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
    }
}
