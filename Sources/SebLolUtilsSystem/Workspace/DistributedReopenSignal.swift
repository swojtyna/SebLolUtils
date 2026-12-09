import Foundation

/// "The user opened the app again" between two copies of the app, as a distributed notification scoped to the bundle
/// id: the copy that quits at launch posts it, the running copy listens and shows its welcome window. Carries no data,
/// so any process posting it can at most open that window. Selector-based: removed when this object goes away.
public final class DistributedReopenSignal: NSObject {

    // MARK: - Properties

    public var onReopen: (() -> Void)?
    private let name: Notification.Name
    private let center: DistributedNotificationCenter

    // MARK: - Lifecycle

    public init(bundleID: String, center: DistributedNotificationCenter = .default()) {
        name = Self.notificationName(bundleID: bundleID)
        self.center = center
        super.init()
    }

    // MARK: - Public

    public static func notificationName(bundleID: String) -> Notification.Name {
        Notification.Name(bundleID + ".reopened")
    }

    /// Sent by the copy that is about to quit. Delivered at once, even to a running copy that is in the background.
    public func post() {
        center.postNotificationName(name, object: nil, userInfo: nil, deliverImmediately: true)
    }

    /// Starts delivering `onReopen` on the main thread.
    public func listen() {
        center.addObserver(
            self,
            selector: #selector(received),
            name: name,
            object: nil,
            suspensionBehavior: .deliverImmediately,
        )
    }
}

// MARK: - Private

private extension DistributedReopenSignal {

    @objc func received() {
        onReopen?()
    }
}
