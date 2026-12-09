import Foundation
import notify
import SebLolUtilsCore

/// `PermissionChangeSignal` for the Darwin notification `com.apple.tcc.access.changed`, which tccd posts right after
/// it stores any privacy change (any app, any service; never while idle). Undocumented name over the public notify
/// API: if macOS stops posting it, polling still finds the change. `onSignal` comes `delay` later on the main thread.
public final class TCCChangeSignal: PermissionChangeSignal {

    nonisolated public static let name = "com.apple.tcc.access.changed"

    // MARK: - Properties

    public var onSignal: (() -> Void)?
    private var token: Int32 = NOTIFY_TOKEN_INVALID

    // MARK: - Lifecycle

    public init(delay: TimeInterval = 0.1) {
        let status = notify_register_dispatch(Self.name, &token, .main) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                MainActor.assumeIsolated { self?.onSignal?() }
            }
        }
        if status != NOTIFY_STATUS_OK {
            token = NOTIFY_TOKEN_INVALID
        }
    }

    isolated deinit {
        if token != NOTIFY_TOKEN_INVALID {
            notify_cancel(token)
        }
    }
}
