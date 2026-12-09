import Foundation
import SebLolUtilsCore

/// `PermissionChangeSignal` for the distributed notification `com.apple.accessibility.api`, which macOS posts when the
/// Accessibility list changes. It can arrive before tccd stores the change, so `onSignal` comes `delay` later; polling
/// covers a later store. Delivered even while the app is in the background (a menu bar app almost always is).
public final class AccessibilityChangeSignal: NSObject, PermissionChangeSignal {

    nonisolated public static let name = Notification.Name("com.apple.accessibility.api")

    // MARK: - Properties

    public var onSignal: (() -> Void)?
    private let center: DistributedNotificationCenter
    private let delay: TimeInterval

    // MARK: - Lifecycle

    public init(center: DistributedNotificationCenter = .default(), delay: TimeInterval = 0.3) {
        self.center = center
        self.delay = delay
        super.init()
        center.addObserver(
            self,
            selector: #selector(received),
            name: Self.name,
            object: nil,
            suspensionBehavior: .deliverImmediately,
        )
    }
}

// MARK: - Private

private extension AccessibilityChangeSignal {

    @objc func received() {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            MainActor.assumeIsolated { self?.onSignal?() }
        }
    }
}
