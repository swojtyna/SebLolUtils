public struct MenuItemModel: Equatable, Sendable {

    public let kind: MenuItemKind
    /// Shown only while Option is held (NSMenuItem.isAlternate).
    public let isAlternate: Bool

    public init(_ kind: MenuItemKind, isAlternate: Bool = false) {
        self.kind = kind
        self.isAlternate = isAlternate
    }
}
