import SebLolUtilsCore
import Testing

@Suite("Hot corners restore plan")
struct HotCornersRestorePlanTests {

    @Test("Writes corners that still read 0, including absent originals; skips the ones the user changed")
    func plan() {
        let absent = HotCornerSetting(action: nil, modifier: nil)
        let originals = [
            HotCornerOriginal(corner: .topLeft, setting: HotCornersFakes.missionControl),
            HotCornerOriginal(corner: .topRight, setting: absent),
            HotCornerOriginal(corner: .bottomRight, setting: HotCornersFakes.missionControl),
        ]
        let current: [HotCorner: HotCornerSetting] = [
            .topLeft: .disabled,
            .topRight: .disabled,
            .bottomRight: HotCornerSetting(action: 4, modifier: 0),
        ]

        let plan = HotCornersRestorePlan(originals: originals, current: current)

        #expect(plan.writes == [.topLeft: HotCornersFakes.missionControl, .topRight: absent])
        #expect(plan.userChanged == [.bottomRight])
    }

    @Test("A corner whose key vanished counts as changed by the user")
    func vanished() {
        let originals = [HotCornerOriginal(corner: .bottomLeft, setting: HotCornersFakes.missionControl)]

        let plan = HotCornersRestorePlan(originals: originals, current: [:])

        #expect(plan.writes.isEmpty)
        #expect(plan.userChanged == [.bottomLeft])
    }
}
