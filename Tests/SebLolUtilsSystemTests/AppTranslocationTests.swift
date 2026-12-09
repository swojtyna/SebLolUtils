@testable import SebLolUtilsSystem
import Testing

@Suite("App Translocation detection")
struct AppTranslocationTests {

    @Test(
        "Detects a translocated bundle path",
        arguments: [
            ("/private/var/folders/xy/T/AppTranslocation/0A1B-2C3D/d/SebLolUtils.app", true),
            ("/Applications/SebLolUtils.app", false),
            ("/Users/someone/Downloads/SebLolUtils.app", false),
            ("/Applications/AppTranslocationHelper.app", false),
        ],
    )
    func detects(path: String, translocated: Bool) {
        #expect(isAppTranslocated(bundlePath: path) == translocated)
    }
}
