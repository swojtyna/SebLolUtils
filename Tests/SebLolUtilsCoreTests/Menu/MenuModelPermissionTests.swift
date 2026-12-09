import SebLolUtilsCore
import Testing

@Suite("Menu model: permissions")
struct MenuModelPermissionTests {

    private let cursorLock = FeatureDescriptor(id: .cursorLock, title: "Cursor Lock", permissions: [.accessibility])
    private let shortcuts = FeatureDescriptor(
        id: .systemShortcuts,
        title: "Block System Shortcuts",
        permissions: [.accessibility, .inputMonitoring],
    )

    @Test("One warning per missing permission naming every enabled feature waiting for it, before feature warnings")
    func warningRows() {
        let failure = MenuItemModel(.warning(title: "⚠︎ Failed", action: .feature(.systemShortcuts, .retry)))
        let state = AppState(features: [
            FeatureRowState(descriptor: cursorLock, isEnabled: true, missingPermissions: [.accessibility]),
            FeatureRowState(
                descriptor: shortcuts,
                isEnabled: true,
                presentation: FeaturePresentation(warnings: [failure]),
                missingPermissions: [.accessibility, .inputMonitoring],
            ),
        ])

        let items = MenuModel(state: state).items

        #expect(Array(items[2 ... 4]) == [
            grant(.accessibility, "⚠︎ Allow Accessibility for Cursor Lock and Block System Shortcuts…"),
            grant(.inputMonitoring, "⚠︎ Allow Input Monitoring for Block System Shortcuts…"),
            failure,
        ])
    }

    @Test("The waiting toggle stays checked and enabled and says what it waits for; the icon is badged")
    func waitingToggle() {
        let state = AppState(features: [
            FeatureRowState(descriptor: shortcuts, isEnabled: true, missingPermissions: Permission.allCases),
        ])

        let sut = MenuModel(state: state)

        #expect(sut.items.contains(MenuItemModel(.toggle(
            title: "Block System Shortcuts",
            subtitle: "Waiting for Accessibility and Input Monitoring permissions",
            isOn: true,
            isEnabled: true,
            action: .toggle(.systemShortcuts),
        ))))
        #expect(sut.icon == .error)
    }

    @Test("A feature that is off shows no permission warning and no badge")
    func offFeatureIsQuiet() {
        let state = AppState(features: [
            FeatureRowState(descriptor: cursorLock, isEnabled: false, missingPermissions: [.accessibility]),
        ])

        let sut = MenuModel(state: state)

        #expect(!sut.items.contains { if case .warning = $0.kind { true } else { false } })
        #expect(sut.icon == .idle)
    }
}

// MARK: - Helpers

private extension MenuModelPermissionTests {

    func grant(_ permission: Permission, _ title: String) -> MenuItemModel {
        MenuItemModel(.warning(title: title, action: .grantPermission(permission)))
    }
}
