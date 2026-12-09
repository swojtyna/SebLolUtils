import SebLolUtilsCore
import Testing

@Suite("Login item command")
struct LoginItemCommandTests {

    @Test(
        "Launch reconcile makes the registration follow the wish",
        arguments: [
            (true, LoginItemStatus.notRegistered, LoginItemCommand?.some(.register)),
            (true, .notFound, .register),
            (true, .enabled, nil),
            (true, .requiresApproval, nil),
            (false, .enabled, .unregister),
            (false, .requiresApproval, .unregister),
            (false, .notRegistered, nil),
            (false, .notFound, nil),
        ] as [(Bool, LoginItemStatus, LoginItemCommand?)],
    )
    func reconcile(wish: Bool, status: LoginItemStatus, expected: LoginItemCommand?) {
        #expect(LoginItemCommand.reconcile(wish: wish, status: status) == expected)
    }

    @Test(
        "A click turns an enabled item off and anything else on",
        arguments: [
            (LoginItemStatus.enabled, LoginItemCommand.unregister),
            (.notRegistered, .register),
            (.requiresApproval, .register),
            (.notFound, .register),
        ] as [(LoginItemStatus, LoginItemCommand)],
    )
    func toggle(status: LoginItemStatus, expected: LoginItemCommand) {
        #expect(LoginItemCommand.toggle(status: status) == expected)
    }
}
