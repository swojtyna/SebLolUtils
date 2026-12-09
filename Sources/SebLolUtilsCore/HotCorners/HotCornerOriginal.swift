/// A corner's setting from before the feature disabled it, kept in the journal so it can be put back.
public struct HotCornerOriginal: Codable, Equatable, Sendable {

    public let corner: HotCorner
    public let setting: HotCornerSetting

    public init(corner: HotCorner, setting: HotCornerSetting) {
        self.corner = corner
        self.setting = setting
    }
}
