@testable import SebLolUtilsSystem
import Testing

@Suite("sysctl string parsing")
struct StringFromSysctlBytesTests {

    @Test("Stops at NUL and trims")
    func parses() {
        let bytes: [CChar] = Array("A593-67B3\n".utf8CString) + [65, 0]

        #expect(stringFromSysctlBytes(bytes) == "A593-67B3")
    }

    @Test("Empty or blank is nil")
    func empty() {
        #expect(stringFromSysctlBytes([]) == nil)
        #expect(stringFromSysctlBytes([0]) == nil)
        #expect(stringFromSysctlBytes(Array(" \n".utf8CString)) == nil)
    }
}
