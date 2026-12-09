import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("OS log sink")
struct OSLogSinkTests {

    @Test("Logs at every level without trapping")
    func logsEveryLevel() {
        let sut: any LogSink = OSLogSink(subsystem: "io.github.swojtyna.SebLolUtils.tests", category: "test")

        for level in [LogLevel.debug, .info, .error] {
            sut.log(level, "smoke")
        }
    }
}
