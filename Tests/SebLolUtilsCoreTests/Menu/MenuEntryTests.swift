import SebLolUtilsCore
import Testing

@Suite("Menu entries with Option alternates")
struct MenuEntryTests {

    private let about = MenuItemModel(.standard(title: "About", action: .about, keyEquivalent: nil))
    private let diagnostics = MenuItemModel(
        .standard(title: "Copy Diagnostic Info", action: .copyDiagnostics, keyEquivalent: nil),
        isAlternate: true,
    )
    private let quit = MenuItemModel(.standard(title: "Quit", action: .quit, keyEquivalent: "q"))

    @Test("An alternate pairs with the item before it")
    func pairs() {
        let entries = MenuEntry.group([about, diagnostics, quit])

        #expect(entries == [MenuEntry(primary: about, alternate: diagnostics), MenuEntry(primary: quit)])
    }

    @Test("An alternate with nothing to replace is dropped")
    func dropsOrphans() {
        let separator = MenuItemModel(.separator)

        let entries = MenuEntry.group([diagnostics, about, diagnostics, diagnostics, separator, diagnostics])

        #expect(entries == [MenuEntry(primary: about, alternate: diagnostics), MenuEntry(primary: separator)])
    }

    @Test("Every alternate in every menu state finds an item to replace")
    func everyMenuStatePairs() {
        let states = [
            AppState(isRawMouseEnabled: true, rawMouseStatus: .active(deviceCount: 1)),
            AppState(isRawMouseEnabled: true, rawMouseStatus: .writeFailed),
            AppState(isRawMouseEnabled: true, rawMouseStatus: .conflict(deviceName: "M", suspectedApps: [])),
        ]

        for state in states {
            let items = MenuModel(state: state).items
            let alternates = MenuEntry.group(items).compactMap(\.alternate)
            #expect(alternates.count == items.filter(\.isAlternate).count)
        }
    }
}
