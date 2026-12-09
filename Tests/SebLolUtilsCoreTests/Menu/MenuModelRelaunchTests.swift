import SebLolUtilsCore
import Testing

@Suite("Menu model: relaunch to finish a permission")
struct MenuModelRelaunchTests {

    private let restore = FeatureDescriptor(
        id: .cursorRestore,
        title: "Restore League Cursor",
        permissions: [.accessibility],
    )
    private let lock = FeatureDescriptor(id: .cursorLock, title: "Cursor Lock", permissions: [.accessibility])

    @Test("Granted but pending a relaunch: the warning offers the relaunch and the toggle says so")
    func relaunchRow() {
        let state = AppState(features: [
            FeatureRowState(
                descriptor: restore,
                isEnabled: true,
                missingPermissions: [.accessibility],
                relaunchPermissions: [.accessibility],
            ),
        ])

        let items = MenuModel(state: state).items

        #expect(items[2] == MenuItemModel(.warning(
            title: "⚠︎ Relaunch to finish Accessibility for Restore League Cursor",
            action: .relaunch,
        )))
        #expect(items.contains(MenuItemModel(.toggle(
            title: "Restore League Cursor",
            subtitle: "Relaunch to finish Accessibility",
            isOn: true,
            isEnabled: true,
            action: .toggle(.cursorRestore),
        ))))
    }

    @Test("Not every waiting feature is past the grant: the row still asks to allow")
    func mixedStaysAllow() {
        let state = AppState(features: [
            FeatureRowState(
                descriptor: restore,
                isEnabled: true,
                missingPermissions: [.accessibility],
                relaunchPermissions: [.accessibility],
            ),
            FeatureRowState(descriptor: lock, isEnabled: true, missingPermissions: [.accessibility]),
        ])

        let items = MenuModel(state: state).items

        #expect(items[2] == MenuItemModel(.warning(
            title: "⚠︎ Allow Accessibility for Restore League Cursor and Cursor Lock…",
            action: .grantPermission(.accessibility),
        )))
    }
}
