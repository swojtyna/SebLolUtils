import Foundation
import IOKit.hid
import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("TCC permission service")
struct TCCPermissionServiceTests {

    @Test("Each permission deep-links to its Privacy & Security list")
    func settingsURLs() {
        #expect(TCCPermissionService.settingsURL(for: .accessibility)?.absoluteString
            == "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
        #expect(TCCPermissionService.settingsURL(for: .inputMonitoring)?.absoluteString
            == "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
    }

    @Test("IOHIDCheckAccess answers map to granted, denied and no entry")
    func hidAccessMapping() {
        #expect(TCCPermissionService.hidAccess(kIOHIDAccessTypeGranted) == .granted)
        #expect(TCCPermissionService.hidAccess(kIOHIDAccessTypeDenied) == .denied)
        #expect(TCCPermissionService.hidAccess(kIOHIDAccessTypeUnknown) == .unknown)
    }
}
