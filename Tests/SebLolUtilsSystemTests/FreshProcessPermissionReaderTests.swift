import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("Fresh process permission reader")
struct FreshProcessPermissionReaderTests {

    @Test("Parses one probe per line and skips anything else the copy printed")
    func parsesOutput() {
        let output = "accessibility trusted=true postEvent=granted\nsome log line\r\n"
            + "inputMonitoring listenEvent=denied\n"

        #expect(FreshProcessPermissionReader.probes(in: output) == [
            .accessibility(isProcessTrusted: true, postEventAccess: .granted),
            .inputMonitoring(listenEventAccess: .denied),
        ])
    }
}
