import SebLolUtilsCore
import Testing

@Suite("Mouse service filter")
struct MouseServiceFilterTests {

    nonisolated struct Row: Sendable, CustomTestStringConvertible {

        let name: String
        let page: Int?
        let usage: Int?
        let type: String?
        let expected: String?

        var testDescription: String { name }

        init(_ name: String, _ page: Int?, _ usage: Int?, _ type: String?, _ expected: String?) {
            self.name = name
            self.page = page
            self.usage = usage
            self.type = type
            self.expected = expected
        }
    }

    nonisolated static let mouseKey = "HIDMouseAcceleration"

    nonisolated static let rows: [Row] = [
        Row("mouse, type missing", 1, 2, nil, mouseKey),
        Row("mouse, type empty", 1, 2, "", mouseKey),
        Row("mouse, mouse type", 1, 2, mouseKey, mouseKey),
        Row("trackpad type", 1, 2, "HIDTrackpadAcceleration", nil),
        Row("generic pointer type", 1, 2, "HIDPointerAcceleration", nil),
        Row("pointer usage 1/1", 1, 1, nil, nil),
        Row("digitizer page 13", 13, 2, nil, nil),
        Row("keyboard 1/6", 1, 6, nil, nil),
        Row("no usage at all", nil, nil, nil, nil),
    ]

    @Test("35. Only Generic Desktop / Mouse services with the mouse acceleration type (or none) pass", arguments: rows)
    func filterTable(row: Row) {
        var properties: [String: Any] = [:]
        properties[MouseServiceFilter.primaryUsagePageKey] = row.page
        properties[MouseServiceFilter.primaryUsageKey] = row.usage
        properties[MouseServiceFilter.accelerationTypeKey] = row.type

        #expect(MouseServiceFilter.accelerationKey(for: properties) == row.expected)
    }

    @Test("A native Bool or a numeric string never counts as a usage")
    func rejectsNonIntegers() {
        let properties: [String: Any] = ["PrimaryUsagePage": true, "PrimaryUsage": "2"]

        #expect(MouseServiceFilter.device(registryID: 1, properties: properties) == nil)
    }

    @Test("Falls back to a generic name and nil IDs")
    func genericName() {
        let device = MouseServiceFilter.device(registryID: 3, properties: ["PrimaryUsagePage": 1, "PrimaryUsage": 2])

        #expect(device == PointerDevice(id: PointerDeviceID(registryID: 3), name: "Mouse"))
    }
}
