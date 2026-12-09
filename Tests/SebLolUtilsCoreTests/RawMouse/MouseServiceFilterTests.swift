import SebLolUtilsCore
import Testing

@Suite("Mouse service filter")
struct MouseServiceFilterTests {

    nonisolated struct Row: Sendable, CustomTestStringConvertible {

        let name: String
        let properties: [String: String]
        let usagePairs: [[Int]]
        let expected: String?

        var testDescription: String { name }

        init(_ name: String, _ properties: [String: String], _ usagePairs: [[Int]], _ expected: String?) {
            self.name = name
            self.properties = properties
            self.usagePairs = usagePairs
            self.expected = expected
        }
    }

    nonisolated static let mouseKey = "HIDMouseAcceleration"

    nonisolated static let rows: [Row] = [
        Row("mouse, type missing", ["page": "1", "usage": "2"], [], mouseKey),
        Row("mouse, mouse type", ["page": "1", "usage": "2", "type": mouseKey], [], mouseKey),
        Row("trackpad type", ["page": "1", "usage": "2", "type": "HIDTrackpadAcceleration"], [], nil),
        Row("pointer usage 1/1", ["page": "1", "usage": "1"], [], nil),
        Row("digitizer page 13", ["page": "13", "usage": "5"], [], nil),
        Row("keyboard 1/6", ["page": "1", "usage": "6"], [], nil),
        Row("no usage at all", [:], [], nil),
        Row("mouse among usage pairs", ["page": "12", "usage": "1"], [[12, 1], [1, 2]], mouseKey),
        Row("usage pairs without mouse", [:], [[1, 6], [12, 1]], nil),
    ]

    @Test("35. Only Generic Desktop / Mouse services with the mouse acceleration type (or none) pass", arguments: rows)
    func filterTable(row: Row) {
        #expect(MouseServiceFilter.accelerationKey(for: makeProperties(row)) == row.expected)
    }
}

// MARK: - Helpers

private extension MouseServiceFilterTests {

    /// Builds the dictionary the IOKit adapter would pass: numbers as Int, the type as String.
    func makeProperties(_ row: Row) -> [String: Any] {
        var properties: [String: Any] = [:]
        properties[MouseServiceFilter.primaryUsagePageKey] = row.properties["page"].flatMap { Int($0) }
        properties[MouseServiceFilter.primaryUsageKey] = row.properties["usage"].flatMap { Int($0) }
        properties[MouseServiceFilter.accelerationTypeKey] = row.properties["type"]
        if !row.usagePairs.isEmpty {
            properties[MouseServiceFilter.usagePairsKey] = row.usagePairs.map {
                [MouseServiceFilter.usagePageKey: $0[0], MouseServiceFilter.usageKey: $0[1]]
            }
        }
        return properties
    }
}
