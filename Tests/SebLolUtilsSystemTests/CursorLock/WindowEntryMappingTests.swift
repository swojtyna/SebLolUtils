import CoreGraphics
import Foundation
import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Cursor Lock: window list mapping")
struct WindowEntryMappingTests {

    @Test("PID, bounds, layer and alpha are read; nothing else is needed")
    func maps() {
        let info: [String: Any] = [
            kCGWindowOwnerPID as String: NSNumber(value: 42),
            kCGWindowBounds as String: CGRect(x: -1920, y: 0, width: 1920, height: 1080).dictionaryRepresentation,
            kCGWindowLayer as String: NSNumber(value: 1000),
            kCGWindowAlpha as String: NSNumber(value: 0.5),
        ]

        let entry = windowEntry(from: info)

        #expect(entry == WindowEntry(
            pid: 42,
            bounds: ScreenRect(x: -1920, y: 0, width: 1920, height: 1080),
            layer: 1000,
            alpha: 0.5,
        ))
    }

    @Test("Without bounds there is no entry; a missing layer and alpha mean 0 and visible")
    func defaults() {
        let bounds = CGRect(x: 0, y: 0, width: 10, height: 10).dictionaryRepresentation
        let noBounds: [String: Any] = [kCGWindowOwnerPID as String: NSNumber(value: 1)]
        let minimal: [String: Any] = [
            kCGWindowOwnerPID as String: NSNumber(value: 1),
            kCGWindowBounds as String: bounds,
        ]

        #expect(windowEntry(from: noBounds) == nil)
        #expect(windowEntry(from: minimal)?.layer == 0)
        #expect(windowEntry(from: minimal)?.alpha == 1)
    }
}
