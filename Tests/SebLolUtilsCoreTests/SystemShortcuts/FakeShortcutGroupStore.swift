import SebLolUtilsCore

/// In-memory group choices; a group never set is blocked.
final class FakeShortcutGroupStore: ShortcutGroupStore {

    var unblocked: Set<ShortcutGroup> = []

    init(unblocked: Set<ShortcutGroup> = []) {
        self.unblocked = unblocked
    }

    func isBlocked(_ group: ShortcutGroup) -> Bool {
        !unblocked.contains(group)
    }

    func setBlocked(_ blocked: Bool, for group: ShortcutGroup) {
        if blocked {
            unblocked.remove(group)
        } else {
            unblocked.insert(group)
        }
    }
}
