import Foundation
import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Hot corner preferences")
struct HotCornerPreferencesTests {

    @Test("Keys follow the Dock's wvous naming per corner")
    func keys() {
        let keys = HotCorner.allCases.map { hotCornerKeys($0) }

        #expect(keys.map(\.action) == ["wvous-tl-corner", "wvous-tr-corner", "wvous-bl-corner", "wvous-br-corner"])
        #expect(hotCornerKeys(.bottomRight).modifier == "wvous-br-modifier")
    }

    @Test("Raw values: numbers read as integers, missing or odd values as absent")
    func conversion() {
        let set = hotCornerSetting(action: NSNumber(value: 2), modifier: NSNumber(value: 1_048_576))
        let missing = hotCornerSetting(action: nil, modifier: "x")

        #expect(set == HotCornerSetting(action: 2, modifier: 1_048_576))
        #expect(missing == HotCornerSetting(action: nil, modifier: nil))
    }
}
