import SebLolUtilsCore
import Testing

@Suite("Third-party tools")
struct ThirdPartyToolsTests {

    @Test("Suspected pointer tools are named, sorted, unknown ids and non-pointer tools ignored")
    func suspectedPointerTools() {
        let running: Set = [
            "io.github.heyitaki.cataclysm", "com.lujjjh.LinearMouse", "com.hegenberg.BetterTouchTool",
            "com.jordanbaird.Ice", "com.apple.finder",
        ]

        #expect(ThirdPartyTools.suspectedPointerTools(runningBundleIDs: running)
            == ["BetterTouchTool", "Cataclysm", "LinearMouse"])
    }

    @Test("Diagnostics name every running tool in list order, by bundle id or executable path")
    func runningTools() {
        let snapshot = ProcessSnapshot(
            bundleIDs: [
                "com.surteesstudios.Bartender", "org.pqrs.Karabiner-Console-User-Server", "com.lujjjh.LinearMouse",
            ],
            executablePaths: ["/Users/someone/Library/Application Support/lot_macOS/lot", "/usr/bin/lot"],
        )

        #expect(ThirdPartyTools.running(in: snapshot) == ["LinearMouse", "Karabiner-Elements", "lot", "Bartender"])
    }

    @Test("Nothing known running: empty")
    func nothingRunning() {
        let snapshot = ProcessSnapshot(bundleIDs: ["com.apple.finder"], executablePaths: ["/usr/bin/lot"])

        #expect(ThirdPartyTools.running(in: snapshot).isEmpty)
    }

    @Test("Every tool is recognizable and named once")
    func listIsWellFormed() {
        let names = ThirdPartyTools.all.map(\.name)

        #expect(Set(names).count == names.count)
        #expect(ThirdPartyTools.all.allSatisfy { !$0.bundleIDs.isEmpty || !$0.executableSuffixes.isEmpty })
    }
}
