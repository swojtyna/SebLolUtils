import SebLolUtilsCore
import Testing

@Suite("Permission probe")
struct PermissionProbeTests {

    @Test(
        "Accessibility needs both reads; no entry only while neither knows the app",
        arguments: [
            (true, TCCAccess.granted, TCCAccess.granted),
            (false, .granted, .denied),
            (true, .denied, .denied),
            (true, .unknown, .denied),
            (false, .denied, .denied),
            (false, .unknown, .unknown),
        ],
    )
    func accessibilityAccess(trusted: Bool, postEvent: TCCAccess, expected: TCCAccess) {
        #expect(PermissionProbe.accessibility(isProcessTrusted: trusted, postEventAccess: postEvent).access == expected)
    }

    @Test("Input Monitoring is the HID listen check")
    func inputMonitoringAccess() {
        #expect(PermissionProbe.inputMonitoring(listenEventAccess: .unknown).access == .unknown)
    }

    @Test(
        "Every probe survives the fresh process's output line",
        arguments: [
            PermissionProbe.accessibility(isProcessTrusted: true, postEventAccess: .denied),
            .accessibility(isProcessTrusted: false, postEventAccess: .unknown),
            .inputMonitoring(listenEventAccess: .granted),
        ],
    )
    func lineRoundTrip(probe: PermissionProbe) {
        #expect(PermissionProbe(line: probe.line) == probe)
    }

    @Test(
        "Lines that are not probes are ignored",
        arguments: [
            "",
            "accessibility",
            "accessibility trusted=yes postEvent=granted",
            "camera listenEvent=granted",
            "inputMonitoring listenEvent=maybe",
        ],
    )
    func rejectsOtherLines(line: String) {
        #expect(PermissionProbe(line: line) == nil)
    }

    @Test("The output format and the diagnostics name every raw answer")
    func texts() {
        let probe = PermissionProbe.accessibility(isProcessTrusted: true, postEventAccess: .granted)

        #expect(probe.line == "accessibility trusted=true postEvent=granted")
        #expect(probe.diagnosticText == "AXIsProcessTrusted=true, HIDCheckAccess(PostEvent)=granted")
        #expect(PermissionProbe.inputMonitoring(listenEventAccess: .denied).line
            == "inputMonitoring listenEvent=denied")
    }
}
