import Foundation
import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Mouse service properties")
struct MouseServicePropertiesTests {

    @Test(
        "Normalizes raw IOKit values before the filter decides",
        arguments: [
            ([:], false),
            (["PrimaryUsagePage": NSNumber(value: 1), "PrimaryUsage": NSNumber(value: 2)], true),
            (["PrimaryUsagePage": NSNumber(value: 1), "PrimaryUsage": NSNumber(value: 6)], false),
            (["PrimaryUsagePage": "1", "PrimaryUsage": "2"], false),
            (["PrimaryUsagePage": NSNumber(value: true), "PrimaryUsage": NSNumber(value: 2)], false),
            (["PrimaryUsagePage": NSNumber(value: 1.5), "PrimaryUsage": NSNumber(value: 2)], false),
        ] as [([String: any Sendable], Bool)],
    )
    func acceptance(raw: [String: any Sendable], accepted: Bool) {
        let properties = mouseServiceProperties { raw[$0] }

        #expect((MouseServiceFilter.device(registryID: 7, properties: properties) != nil) == accepted)
    }

    @Test("Reads detail keys only for services with the mouse usage")
    func detailKeysOnlyForMice() {
        var requested: [String] = []
        let keyboard: [String: Any] = ["PrimaryUsagePage": NSNumber(value: 1), "PrimaryUsage": NSNumber(value: 6)]

        _ = mouseServiceProperties { key in
            requested.append(key)
            return keyboard[key]
        }

        #expect(requested == ["PrimaryUsagePage", "PrimaryUsage"])
    }

    @Test("Describes the device with id, name and display-only vendor/product from NSNumber values")
    func description() {
        let raw: [String: Any] = [
            "PrimaryUsagePage": NSNumber(value: 1),
            "PrimaryUsage": NSNumber(value: 2),
            "Product": "Basilisk",
            "VendorID": NSNumber(value: 0x1532),
            "ProductID": NSNumber(value: 0x99),
        ]

        let properties = mouseServiceProperties { raw[$0] }

        #expect(MouseServiceFilter.device(registryID: 0x1_0000_1125, properties: properties) == PointerDevice(
            id: PointerDeviceID(registryID: 0x1_0000_1125),
            name: "Basilisk",
            vendorID: 0x1532,
            productID: 0x99,
        ))
    }
}
