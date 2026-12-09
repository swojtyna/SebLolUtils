import Foundation
import SebLolUtilsCore
import ServiceManagement

/// `LoginItemService` over `SMAppService.mainApp` (no helper, no LaunchAgent plist).
public final class SMAppServiceLoginItem: LoginItemService {

    // MARK: - Properties

    private let service: SMAppService
    private let bundlePath: String

    public var status: LoginItemStatus {
        switch service.status {
        case .enabled:
            .enabled
        case .requiresApproval:
            .requiresApproval
        case .notFound:
            .notFound
        case .notRegistered:
            .notRegistered
        @unknown default:
            .notFound
        }
    }

    /// True when registering is refused because the app runs translocated.
    public var isTranslocated: Bool {
        isAppTranslocated(bundlePath: bundlePath)
    }

    // MARK: - Lifecycle

    public init(service: SMAppService = .mainApp, bundlePath: String = Bundle.main.bundlePath) {
        self.service = service
        self.bundlePath = bundlePath
    }

    // MARK: - LoginItemService

    /// Throws `LoginItemRegistrationError.appTranslocated` instead of registering a vanishing path.
    public func register() throws {
        guard !isTranslocated else { throw LoginItemRegistrationError.appTranslocated }
        try service.register()
    }

    public func unregister() throws {
        try service.unregister()
    }

    public func openSystemSettingsLoginItems() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
