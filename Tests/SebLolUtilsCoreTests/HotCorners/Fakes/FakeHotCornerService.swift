import SebLolUtilsCore

/// In-memory Dock corner preferences. A written setting with both fields nil removes the corner.
final class FakeHotCornerService: HotCornerService {

    var current: [HotCorner: HotCornerSetting]
    var managed = false
    var failWrites = false
    /// Runs before each write is applied, e.g. to look at the journal at that moment.
    var onWrite: (() -> Void)?
    private(set) var writes: [[HotCorner: HotCornerSetting]] = []

    init(_ current: [HotCorner: HotCornerSetting] = [:]) {
        self.current = current
    }

    func settings() -> [HotCorner: HotCornerSetting] {
        current
    }

    func isManaged() -> Bool {
        managed
    }

    func write(_ settings: [HotCorner: HotCornerSetting]) throws {
        onWrite?()
        guard !failWrites else {
            throw FakeError.saveFailed
        }
        writes.append(settings)
        for (corner, setting) in settings {
            current[corner] = setting.action == nil && setting.modifier == nil ? nil : setting
        }
    }
}
