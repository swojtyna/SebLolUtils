import SebLolUtilsCore
import Testing

@Suite("Diagnostic report")
struct DiagnosticReportTests {

    private let info = AppInfo(
        version: "0.1.0",
        build: "7",
        osVersion: "Version 26.7 (Build 25H12)",
        architecture: "arm64",
    )
    private let expected = """
    SebLolUtils 0.1.0 (7)
    macOS: Version 26.7 (Build 25H12), arm64
    Policy: whileFrontmost
    League: match frontmost, client open
    Launch at Login: requires approval, last change failed: Operation not permitted
    Other tools running: LinearMouse, Karabiner-Elements
    Raw Mouse: on, status active on 1 device(s)
    Mice: 0

    """

    @Test("App and League lines first, then running third-party tools, then every feature's own lines")
    func fullText() {
        let sut = DiagnosticReport(
            info: info,
            state: AppState(
                league: LeagueState(match: .frontmost, isClientOpen: true),
                loginItemStatus: .requiresApproval,
                loginItemError: "Operation not permitted",
            ),
            policy: .whileFrontmost,
            featureLines: ["Raw Mouse: on, status active on 1 device(s)", "Mice: 0"],
            runningTools: ["LinearMouse", "Karabiner-Elements"],
        )

        #expect(sut.text == expected)
    }

    @Test("No game and no features: only the app lines")
    func noFeatures() {
        let sut = DiagnosticReport(info: info, state: AppState(), policy: .whileRunning, featureLines: [])

        #expect(sut.text.hasSuffix("Policy: whileRunning\nLeague: match not running, client closed\n"
            + "Launch at Login: not registered\nOther tools running: none\n"))
    }
}
