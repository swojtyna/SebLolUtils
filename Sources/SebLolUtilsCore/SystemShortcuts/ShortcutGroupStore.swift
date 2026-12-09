/// Which groups the user wants blocked (the submenu checkboxes). A group never set is blocked.
@MainActor
public protocol ShortcutGroupStore: AnyObject {

    func isBlocked(_ group: ShortcutGroup) -> Bool
    func setBlocked(_ blocked: Bool, for group: ShortcutGroup)
}
