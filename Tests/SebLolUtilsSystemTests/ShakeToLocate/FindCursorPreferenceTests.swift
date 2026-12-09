import Foundation
import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Shake to Locate preference parsing")
struct FindCursorPreferenceTests {

    @Test("Missing key is Apple's default")
    func absent() {
        #expect(findCursorPreference(from: nil) == .absent)
    }

    @Test("Booleans map to enabled / disabled")
    func booleans() {
        #expect(findCursorPreference(from: kCFBooleanTrue) == .disabled)
        #expect(findCursorPreference(from: kCFBooleanFalse) == .enabled)
    }

    @Test("Numbers and strings are not booleans to SkyLight: left alone")
    func otherTypes() {
        #expect(findCursorPreference(from: NSNumber(value: 1)) == .unrecognized)
        #expect(findCursorPreference(from: "YES" as NSString) == .unrecognized)
    }
}
