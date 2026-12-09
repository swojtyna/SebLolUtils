/// Picks the game window out of the window list: the game's PID, visible, both sides at least 200 pt, largest area;
/// the list is front to back, so a tie keeps the front-most.
public enum GameWindowSelection {

    public static func select(entries: [WindowEntry], gamePID: Int32?, displays: [LockDisplay]) -> DetectedWindow? {
        guard let gamePID else {
            return nil
        }
        var best: WindowEntry?
        for entry in entries where isCandidate(entry, pid: gamePID) {
            if area(of: entry) > best.map(area(of:)) ?? 0 {
                best = entry
            }
        }
        return best.map { DetectedWindow(frame: $0.bounds, mode: mode(of: $0, displays: displays)) }
    }

    /// Layer 0 has macOS chrome; a bare window covering a display is display-sized.
    public static func mode(of entry: WindowEntry, displays: [LockDisplay]) -> WindowMode {
        if displays.contains(where: { $0.bounds == entry.bounds }) {
            return .displaySized
        }
        return entry.layer == 0 ? .windowed : .borderless
    }
}

// MARK: - Private

private extension GameWindowSelection {

    static func isCandidate(_ entry: WindowEntry, pid: Int32) -> Bool {
        entry.pid == pid && entry.alpha > 0 && entry.bounds.width >= LockGeometry.minimumSide
            && entry.bounds.height >= LockGeometry.minimumSide
    }

    static func area(of entry: WindowEntry) -> Double {
        entry.bounds.width * entry.bounds.height
    }
}
