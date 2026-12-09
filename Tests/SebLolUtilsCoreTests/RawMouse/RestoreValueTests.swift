import SebLolUtilsCore
import Testing

@Suite("Restore value")
struct RestoreValueTests {

    nonisolated struct Row: Sendable, CustomTestStringConvertible {

        let original: Int32
        let global: Int32?
        let system: Int32?
        let expected: Int32?

        var testDescription: String {
            "original \(original), global \(String(describing: global)), system \(String(describing: system))"
        }

        init(_ original: Int32, _ global: Int32?, _ system: Int32?, _ expected: Int32?) {
            self.original = original
            self.global = global
            self.system = system
            self.expected = expected
        }
    }

    nonisolated static let rows: [Row] = [
        // Followed the system: use the current system value when it is usable.
        Row(98_304, 98_304, 131_072, 131_072),
        Row(98_304, 98_304, 98_304, 98_304),
        Row(98_304, 98_304, nil, 98_304),
        Row(98_304, 98_304, -1, 98_304),
        // Per-device value set on purpose: give it back whatever the system says.
        Row(45_056, 98_304, 131_072, 45_056),
        Row(45_056, 98_304, nil, 45_056),
        Row(45_056, 98_304, -1, 45_056),
        // System unreadable at capture.
        Row(45_056, nil, 98_304, 45_056),
        Row(45_056, nil, nil, 45_056),
        Row(45_056, nil, -1, 45_056),
        // Broken invariant (tampered record): never write -1 back; fall back to the system value or nothing.
        Row(-1, -1, 98_304, 98_304),
        Row(-1, 98_304, nil, nil),
        Row(-1, nil, -1, nil),
    ]

    @Test("36. Restore value for every original / global-at-capture / system combination", arguments: rows)
    func restoreValueTable(row: Row) {
        let entry = HeldDevice(
            registryID: 1,
            key: "HIDMouseAcceleration",
            original: row.original,
            globalAtCapture: row.global,
            name: "Mouse 1",
        )

        #expect(restoreValue(for: entry, system: row.system) == row.expected)
    }
}
