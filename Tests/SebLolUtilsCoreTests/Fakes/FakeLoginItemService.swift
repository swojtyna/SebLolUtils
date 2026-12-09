import SebLolUtilsCore

final class FakeLoginItemService: LoginItemService {

    var status: LoginItemStatus
    var failCalls = false
    private(set) var openedSystemSettings = 0

    init(status: LoginItemStatus = .notRegistered) {
        self.status = status
    }

    func register() throws {
        guard !failCalls else {
            throw FakeError.loginItemFailed
        }
        status = .enabled
    }

    func unregister() throws {
        guard !failCalls else {
            throw FakeError.loginItemFailed
        }
        status = .notRegistered
    }

    func openSystemSettingsLoginItems() {
        openedSystemSettings += 1
    }
}
