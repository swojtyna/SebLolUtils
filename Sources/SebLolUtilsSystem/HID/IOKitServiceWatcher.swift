import Dispatch
import IOKit

/// Calls `onChange` on the main queue whenever IOKit services of `className` appear or terminate.
/// Public API only (`IOServiceAddMatchingNotification`). Appearance says only *that* something changed (the owner
/// re-enumerates); termination carries the registry ids of the terminated services. Returns nil when IOKit refuses
/// the notification port, so the owner can fall back to polling.
nonisolated final class IOKitServiceWatcher {

    // MARK: - Properties

    private let port: IONotificationPortRef
    private let onChange: @MainActor (IOKitServiceChange) -> Void
    private var iterators: [io_iterator_t] = []

    // MARK: - Lifecycle

    init?(className: String, onChange: @escaping @MainActor (IOKitServiceChange) -> Void) {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return nil }
        self.port = port
        self.onChange = onChange
        IONotificationPortSetDispatchQueue(port, DispatchQueue.main)
        let appeared: IOServiceMatchingCallback = { refcon, iterator in
            drainIOIterator(iterator)
            deliverIOKitServiceChange(.appeared, to: refcon)
        }
        let terminated: IOServiceMatchingCallback = { refcon, iterator in
            deliverIOKitServiceChange(drainTerminatedRegistryIDs(iterator), to: refcon)
        }
        guard
            arm(kIOFirstMatchNotification, className: className, callback: appeared),
            arm(kIOTerminatedNotification, className: className, callback: terminated)
        else { return nil }
    }

    deinit {
        iterators.forEach { IOObjectRelease($0) }
        IONotificationPortDestroy(port)
    }

    // MARK: - Internal

    /// Runs `onChange` for a C callback that got `self` as refcon (always on the main queue).
    func deliver(_ change: IOKitServiceChange) {
        let onChange = onChange
        MainActor.assumeIsolated { onChange(change) }
    }
}

// MARK: - Private

nonisolated private extension IOKitServiceWatcher {

    func arm(_ type: String, className: String, callback: IOServiceMatchingCallback) -> Bool {
        var iterator: io_iterator_t = 0
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        let result = IOServiceAddMatchingNotification(
            port,
            type,
            IOServiceMatching(className),
            callback,
            refcon,
            &iterator,
        )
        guard result == KERN_SUCCESS else { return false }
        iterators.append(iterator)
        // The notification is armed only after the iterator has been emptied once.
        drainIOIterator(iterator)
        return true
    }
}
