/// What giving the originals back means right now: write the corners that still read what the feature wrote; leave
/// the ones the user changed since (the user wins).
public struct HotCornersRestorePlan: Equatable, Sendable {

    public let writes: [HotCorner: HotCornerSetting]
    public let userChanged: [HotCorner]

    public init(originals: [HotCornerOriginal], current: [HotCorner: HotCornerSetting]) {
        var writes: [HotCorner: HotCornerSetting] = [:]
        var userChanged: [HotCorner] = []
        for original in originals {
            let now = current[original.corner] ?? HotCornerSetting(action: nil, modifier: nil)
            if now.isDisabledByFeature {
                writes[original.corner] = original.setting
            } else {
                userChanged.append(original.corner)
            }
        }
        self.writes = writes
        self.userChanged = userChanged
    }
}
