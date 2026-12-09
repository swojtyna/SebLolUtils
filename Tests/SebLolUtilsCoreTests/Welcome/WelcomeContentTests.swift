import SebLolUtilsCore
import Testing

@Suite("Welcome content")
struct WelcomeContentTests {

    private let sut = WelcomeContent.standard

    @Test("Six features in menu order, titled like the menu, each with the permission it asks for")
    func features() {
        let rows = sut.features.map { "\($0.title): \($0.permission)" }

        #expect(rows == [
            "Raw Mouse in Game: No permission",
            "Cursor Lock: Input Monitoring",
            "Disable Hot Corners: No permission",
            "Disable Shake to Locate: No permission",
            "Block System Shortcuts: No permission",
            "Restore League Cursor: Accessibility",
        ])
    }

    @Test("Only Restore League Cursor is marked experimental")
    func experimental() {
        #expect(sut.features.filter(\.isExperimental).map(\.title) == ["Restore League Cursor"])
    }

    @Test("Says where the icon lives, the macOS 26 Menu Bar setting, the safety line and the two buttons")
    func hints() {
        #expect(sut.menuBarHint.contains("menu bar"))
        #expect(sut.menuBarHint.contains("System Settings → Menu Bar"))
        #expect(sut.safety.contains("never touches game files or memory"))
        #expect(sut.safety.contains("key press"))
        #expect([sut.openMenuTitle, sut.doneTitle] == ["Open Menu", "Done"])
    }

    @Test("Feature lines stay one short sentence")
    func shortSummaries() {
        #expect(sut.features.allSatisfy { $0.summary.count <= 60 && $0.summary.hasSuffix(".") })
    }
}
