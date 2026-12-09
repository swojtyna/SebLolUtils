import Foundation
import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Mouse device filter")
struct MousePointerDeviceTests {

    @Test(
        "Accepts mouse usage 1/2 unless it is a trackpad",
        arguments: [
            ([:], false),
            (["PrimaryUsagePage": 1, "PrimaryUsage": 2], true),
            (["PrimaryUsagePage": 1, "PrimaryUsage": 6], false),
            (["PrimaryUsagePage": 1, "PrimaryUsage": 1], false),
            (["PrimaryUsagePage": 13, "PrimaryUsage": 2], false),
            (["PrimaryUsagePage": 1, "PrimaryUsage": 2, "HIDPointerAccelerationType": "HIDTrackpadAcceleration"],
             false),
            (["PrimaryUsagePage": 1, "PrimaryUsage": 2, "HIDPointerAccelerationType": "HIDMouseAcceleration"], true),
            (["PrimaryUsagePage": "1", "PrimaryUsage": "2"], false),
            (["PrimaryUsagePage": true, "PrimaryUsage": 2], false),
        ] as [([String: any Sendable], Bool)],
    )
    func acceptance(properties: [String: any Sendable], accepted: Bool) {
        let device = mousePointerDevice(registryID: 7, properties: properties.mapValues { $0 as Any })

        #expect((device != nil) == accepted)
    }

    @Test("Uses the named acceleration key, or HIDMouseAcceleration when missing or empty")
    func accelerationKey() {
        let mouse: [String: Any] = ["PrimaryUsagePage": 1, "PrimaryUsage": 2]
        var named = mouse
        named["HIDPointerAccelerationType"] = "HIDPointerAcceleration"
        var empty = mouse
        empty["HIDPointerAccelerationType"] = ""

        #expect(mousePointerDevice(registryID: 1, properties: mouse)?.accelerationKey == "HIDMouseAcceleration")
        #expect(mousePointerDevice(registryID: 1, properties: named)?.accelerationKey == "HIDPointerAcceleration")
        #expect(mousePointerDevice(registryID: 1, properties: empty)?.accelerationKey == "HIDMouseAcceleration")
    }

    @Test("Describes the device with id, name and display-only vendor/product")
    func description() {
        let properties: [String: Any] = [
            "PrimaryUsagePage": NSNumber(value: 1),
            "PrimaryUsage": NSNumber(value: 2),
            "Product": "Basilisk",
            "VendorID": NSNumber(value: 0x1532),
            "ProductID": NSNumber(value: 0x99),
        ]

        let device = mousePointerDevice(registryID: 0x1_0000_1125, properties: properties)

        #expect(device == PointerDevice(
            id: PointerDeviceID(registryID: 0x1_0000_1125),
            name: "Basilisk",
            vendorID: 0x1532,
            productID: 0x99,
        ))
    }

    @Test("Falls back to a generic name and nil IDs")
    func genericName() {
        let device = mousePointerDevice(registryID: 3, properties: ["PrimaryUsagePage": 1, "PrimaryUsage": 2])

        #expect(device?.name == "Mouse")
        #expect(device?.vendorID == nil)
        #expect(device?.productID == nil)
    }
}
