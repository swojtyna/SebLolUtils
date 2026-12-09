/// Identifies an arrangement of displays (which ones, where, how big), to notice when it changes.
public enum DisplayLayout {

    public static func fingerprint(_ displays: [LockDisplay]) -> String {
        displays
            .map { "\($0.id)@\(Int($0.bounds.x)),\(Int($0.bounds.y)),\(Int($0.bounds.width))x\(Int($0.bounds.height))" }
            .sorted()
            .joined(separator: ";")
    }
}
