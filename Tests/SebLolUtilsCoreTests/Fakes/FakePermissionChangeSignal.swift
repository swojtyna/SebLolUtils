import SebLolUtilsCore

final class FakePermissionChangeSignal: PermissionChangeSignal {

    var onSignal: (() -> Void)?

    func fire() {
        onSignal?()
    }
}
