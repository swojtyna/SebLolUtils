public enum MenuItemKind: Equatable, Sendable {

    /// Disabled first line; `showsGameIcon` when the League client or match is detected.
    case statusLine(title: String, showsGameIcon: Bool)
    /// Small title over a group of items (`NSMenuItem.sectionHeader`), e.g. "During a match" over the features.
    case sectionHeader(title: String)
    /// Disabled gray line, e.g. a one-time recovery message.
    case info(title: String)
    /// Checkmark item with a live subtitle (`NSMenuItem.subtitle`).
    case toggle(title: String, subtitle: String?, isOn: Bool, isEnabled: Bool, action: MenuAction)
    /// Clickable row starting with ⚠︎, worded as the fix.
    case warning(title: String, action: MenuAction)
    /// Plain item such as About or Quit.
    case standard(title: String, action: MenuAction, keyEquivalent: String?)
    /// Item that opens a nested menu of `items` (e.g. a feature's options as checkmark items).
    case submenu(title: String, items: [MenuItemModel])
    case separator
}
