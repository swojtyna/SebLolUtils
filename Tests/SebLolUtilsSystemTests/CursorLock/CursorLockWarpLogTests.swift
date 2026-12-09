import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("Cursor Lock: debug warp log")
struct CursorLockWarpLogTests {

    @Test("A row has the uptime and both points; whole points without decimals")
    func line() {
        let row = CursorLockWarpLog.line(
            uptime: 12.5,
            from: ScreenPoint(x: 1930.5, y: -3),
            to: ScreenPoint(x: 1919, y: 0),
        )

        #expect(row == "12.5000,1930.5,-3,1919,0")
    }

    @Test("Off unless the hidden default is set")
    func offByDefault() throws {
        let suite = "io.github.swojtyna.SebLolUtils.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let before = CursorLockWarpLog.make(defaults: defaults, bundleID: "test")

        defaults.set(true, forKey: CursorLockWarpLog.defaultsKey)

        #expect(before == nil)
        #expect(CursorLockWarpLog.make(defaults: defaults, bundleID: "test") != nil)
        defaults.removePersistentDomain(forName: suite)
    }

    @Test("Flush writes the header once, then appends rows; an empty flush writes nothing")
    func flush() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = directory.appendingPathComponent("cursor-lock.csv")
        let sut = CursorLockWarpLog(fileURL: file)
        let point = ScreenPoint(x: 1, y: 2)

        sut.record(from: point, to: point)
        sut.flush()
        sut.flush()
        sut.record(from: point, to: point)
        sut.flush()

        let rows = try String(contentsOf: file, encoding: .utf8).split(separator: "\n")
        #expect(rows.count == 3)
        #expect(rows.first.map(String.init) == CursorLockWarpLog.header)
        try? FileManager.default.removeItem(at: directory)
    }
}
