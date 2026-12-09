import SebLolUtilsCore
import Testing

@Suite("Menu sections")
struct MenuSectionTests {

    private let status = MenuEntry(primary: MenuItemModel(.statusLine(title: "No game running", showsGameIcon: false)))
    private let separator = MenuEntry(primary: MenuItemModel(.separator))
    private let header = MenuEntry(primary: MenuItemModel(.sectionHeader(title: "During a match")))
    private let toggle = MenuEntry(primary: MenuItemModel(.toggle(
        title: "Raw Mouse",
        subtitle: nil,
        isOn: false,
        isEnabled: true,
        action: .toggle(.rawMouse),
    )))
    private let quit = MenuEntry(primary: MenuItemModel(.standard(title: "Quit", action: .quit, keyEquivalent: "q")))

    @Test("A header owns the entries up to the next separator; the separators around it become boundaries")
    func headerRunsToSeparator() {
        let sections = MenuSection.split([status, separator, header, toggle, separator, quit])

        #expect(sections == [
            MenuSection(entries: [status]),
            MenuSection(header: "During a match", entries: [toggle]),
            MenuSection(entries: [quit]),
        ])
    }

    @Test("Without a header everything is one section")
    func noHeader() {
        #expect(MenuSection.split([status, separator, quit]) == [MenuSection(entries: [status, separator, quit])])
    }

    @Test("The Raw Mouse menu puts its toggle under During a match")
    func realMenu() {
        let entries = MenuEntry.group(MenuModel(state: AppState(features: [
            FeatureRowState(descriptor: RawMouseMenuText.descriptor, isEnabled: false),
        ])).items)

        let headed = MenuSection.split(entries).filter { $0.header != nil }

        #expect(headed.map(\.header) == ["During a match"])
        #expect(headed.first?.entries.count == 1)
    }
}
