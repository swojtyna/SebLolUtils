import SebLolUtilsCore
import Testing

@Suite("Menu model: stale permission entry")
struct MenuModelStaleEntryTests {

    private let restore = FeatureDescriptor(id: .cursorRestore, title: "Restore Cursor", permissions: [.accessibility])
    private let hint = "Still not allowed? Remove SebLolUtils in Settings (–) and add it again"

    @Test("Still denied after a visit to Settings: the Allow row is followed by the remove-and-add row, same link")
    func hintRow() {
        let state = AppState(features: [
            FeatureRowState(
                descriptor: restore,
                isEnabled: true,
                missingPermissions: [.accessibility],
                stalePermissions: [.accessibility],
            ),
        ])

        let items = MenuModel(state: state).items

        #expect(Array(items[2 ... 3]) == [
            MenuItemModel(.warning(
                title: "⚠︎ Allow Accessibility for Restore Cursor…",
                action: .grantPermission(.accessibility),
            )),
            MenuItemModel(.warning(title: hint, action: .grantPermission(.accessibility))),
        ])
    }

    @Test("No visit yet: only the Allow row")
    func noHint() {
        let state = AppState(features: [
            FeatureRowState(descriptor: restore, isEnabled: true, missingPermissions: [.accessibility]),
        ])

        let titles = MenuModel(state: state).items.compactMap { item -> String? in
            if case .warning(let title, _) = item.kind { title } else { nil }
        }

        #expect(titles == ["⚠︎ Allow Accessibility for Restore Cursor…"])
    }
}
