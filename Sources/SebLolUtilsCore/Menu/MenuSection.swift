/// A run of menu entries, optionally under a section header, for renderers with native sections (SwiftUI `Section`
/// in a menu draws the header and separates sections itself). The separators around a headed section are dropped
/// for that reason; separators inside header-less sections stay.
public struct MenuSection: Equatable, Sendable {

    public let header: String?
    public let entries: [MenuEntry]

    public init(header: String? = nil, entries: [MenuEntry]) {
        self.header = header
        self.entries = entries
    }

    // MARK: - Public

    /// A header starts a section that runs up to the next separator; everything else stays in header-less sections.
    /// The separator before a header and the one ending its section become the section boundaries.
    public static func split(_ entries: [MenuEntry]) -> [Self] {
        var sections = [Self(entries: [])]
        for entry in entries {
            let last = sections[sections.count - 1]
            switch entry.primary.kind {
            case .sectionHeader(let title):
                sections[sections.count - 1] = last.droppingTrailingSeparator
                sections.append(Self(header: title, entries: []))
            case .separator where last.header != nil:
                sections.append(Self(entries: []))
            default:
                sections[sections.count - 1] = Self(header: last.header, entries: last.entries + [entry])
            }
        }
        return sections.filter { $0.header != nil || !$0.entries.isEmpty }
    }
}

// MARK: - Private

private extension MenuSection {

    var droppingTrailingSeparator: Self {
        guard entries.last?.primary.kind == .separator else {
            return self
        }
        return Self(header: header, entries: Array(entries.dropLast()))
    }
}
