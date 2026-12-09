import Foundation
import SebLolUtilsSystem
import Testing

@Suite("Distributed reopen signal")
struct DistributedReopenSignalTests {

    @Test("The notification name is scoped to the bundle id, so other apps' copies never trigger it")
    func scopedName() {
        let name = DistributedReopenSignal.notificationName(bundleID: "io.example.App")

        #expect(name.rawValue == "io.example.App.reopened")
        #expect(name != DistributedReopenSignal.notificationName(bundleID: "io.example.Other"))
    }
}
