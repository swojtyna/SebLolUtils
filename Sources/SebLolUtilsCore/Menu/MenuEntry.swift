/// One visible menu row and the item that replaces it while Option is held (`NSMenuItem.isAlternate` semantics:
/// an alternate follows the item it replaces).
public struct MenuEntry: Equatable, Sendable {

    public let primary: MenuItemModel
    public let alternate: MenuItemModel?

    public init(primary: MenuItemModel, alternate: MenuItemModel? = nil) {
        self.primary = primary
        self.alternate = alternate
    }

    // MARK: - Public

    /// Pairs each alternate with the item before it. An alternate with nothing before it, or after another
    /// alternate or a separator, is dropped: there is nothing for it to replace.
    public static func group(_ items: [MenuItemModel]) -> [Self] {
        items.reduce(into: []) { entries, item in
            guard item.isAlternate else {
                entries.append(Self(primary: item))
                return
            }
            guard let last = entries.last, last.alternate == nil, last.primary.kind != .separator else {
                return
            }
            entries[entries.count - 1] = Self(primary: last.primary, alternate: item)
        }
    }
}
