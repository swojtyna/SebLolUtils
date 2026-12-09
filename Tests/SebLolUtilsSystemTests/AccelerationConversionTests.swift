import Foundation
@testable import SebLolUtilsSystem
import Testing

/// Plain tables instead of parameterized tests: this suite sorts first and so runs first in the whole test run, where
/// every per-case cost (task, events, argument descriptions) also pays the process's cold-start work. One case per
/// test keeps it at a few microseconds.
@Suite("Acceleration value conversion")
struct AccelerationConversionTests {

    @Test("Reads an Int32 acceleration from a property value")
    func readsNumber() {
        let table: [(NSNumber, Int32)] = [
            (NSNumber(value: 98304), 98304),
            (NSNumber(value: -1), -1),
            (NSNumber(value: 0), 0),
            (NSNumber(value: 98304.0), 98304),
        ]

        #expect(table.map { accelerationValue($0.0) } == table.map(\.1))
    }

    @Test("Rejects missing, non-numeric, boolean, fractional and out-of-range values")
    func rejects() {
        let values: [(any Sendable)?] = [
            nil, "98304", true, NSNumber(value: 1.5), NSNumber(value: Int64(Int32.max) + 1),
        ]

        #expect(values.allSatisfy { accelerationValue($0) == nil })
    }

    @Test("Converts com.apple.mouse.scaling to 16.16 fixed point")
    func scaling() {
        let table: [(NSNumber, Int32?)] = [
            (NSNumber(value: 1.5), 98304),
            (NSNumber(value: 0.6875), 45056),
            (NSNumber(value: 0), 0),
            (NSNumber(value: -1), -65536),
            (NSNumber(value: 1e10), nil),
        ]

        #expect(table.map { accelerationFromScaling($0.0) } == table.map(\.1))
    }

    @Test("Scaling rejects missing and non-numeric values")
    func scalingRejects() {
        #expect(accelerationFromScaling(nil) == nil)
        #expect(accelerationFromScaling("1.5") == nil)
        #expect(accelerationFromScaling(kCFBooleanTrue) == nil)
    }

    @Test("Reads HIDMouseAcceleration from the IOHIDSystem HIDParameters dictionary")
    func hidParameters() {
        let parameters: NSDictionary = ["HIDMouseAcceleration": NSNumber(value: 98304), "HIDTrackpadAcceleration": 0]

        #expect(accelerationFromHIDParameters(parameters) == 98304)
        #expect(accelerationFromHIDParameters(["HIDTrackpadAcceleration": 1] as NSDictionary) == nil)
        #expect(accelerationFromHIDParameters(NSNumber(value: 98304)) == nil)
        #expect(accelerationFromHIDParameters(nil) == nil)
    }
}
