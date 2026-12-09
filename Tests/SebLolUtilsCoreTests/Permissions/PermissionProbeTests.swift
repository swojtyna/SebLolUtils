import SebLolUtilsCore
import Testing

@Suite("Permission probe diagnostics")
struct PermissionProbeTests {

    @Test("The Accessibility line shows every raw answer and the verdict")
    func accessibilityLine() {
        let probe = PermissionProbe.accessibility(
            postEventAccess: .denied,
            isProcessTrusted: true,
            canPostEvents: false,
        )

        #expect(probe.diagnosticLine == "Accessibility: HIDCheckAccess(PostEvent)=denied, AXIsProcessTrusted=true, "
            + "CGPreflightPostEventAccess=false -> denied")
    }

    @Test("The Input Monitoring line shows every raw answer and the verdict")
    func inputMonitoringLine() {
        let probe = PermissionProbe.inputMonitoring(listenEventAccess: .granted, canListenEvents: false)

        #expect(probe.diagnosticLine == "Input Monitoring: HIDCheckAccess(ListenEvent)=granted, "
            + "CGPreflightListenEventAccess=false -> granted")
    }
}
