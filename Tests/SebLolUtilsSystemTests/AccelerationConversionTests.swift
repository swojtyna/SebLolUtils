import Foundation
@testable import SebLolUtilsSystem
import Testing

@Suite("Acceleration value conversion")
struct AccelerationConversionTests {

    @Test(
        "Reads an Int32 acceleration from a property value",
        arguments: [
            (NSNumber(value: 98304), Int32(98304)),
            (NSNumber(value: -1), -1),
            (NSNumber(value: 0), 0),
            (NSNumber(value: 98304.0), 98304),
        ] as [(NSNumber, Int32)],
    )
    func readsNumber(value: NSNumber, expected: Int32) {
        #expect(accelerationValue(value) == expected)
    }

    @Test(
        "Rejects missing, non-numeric, boolean, fractional and out-of-range values",
        arguments: [
            nil, "98304", true, NSNumber(value: 1.5), NSNumber(value: Int64(Int32.max) + 1),
        ] as [(any Sendable)?],
    )
    func rejects(value: (any Sendable)?) {
        #expect(accelerationValue(value) == nil)
    }

    @Test(
        "Converts com.apple.mouse.scaling to 16.16 fixed point",
        arguments: [
            (NSNumber(value: 1.5), Int32?(98304)),
            (NSNumber(value: 0.6875), 45056),
            (NSNumber(value: 0), 0),
            (NSNumber(value: -1), -65536),
            (NSNumber(value: 1e10), nil),
        ] as [(NSNumber, Int32?)],
    )
    func scaling(value: NSNumber, expected: Int32?) {
        #expect(accelerationFromScaling(value) == expected)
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
