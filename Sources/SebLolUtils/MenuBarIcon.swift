import AppKit
import SebLolUtilsCore

/// Template glyphs for the status item (menu-ux.md §4): outline mouse while nothing is changed, filled mouse while
/// Raw Mouse holds devices, outline mouse with an exclamation badge when something needs attention.
enum MenuBarIcon {

    // MARK: - Public

    static func image(for state: IconState) -> NSImage {
        let image = glyph(for: state)
        image.accessibilityDescription = accessibilityLabel(for: state)
        return image
    }

    static func accessibilityLabel(for state: IconState) -> String {
        switch state {
        case .idle:
            "SebLolUtils"
        case .holding:
            "SebLolUtils, raw mouse active"
        case .error:
            "SebLolUtils, needs attention"
        }
    }
}

// MARK: - Private

private extension MenuBarIcon {

    enum Constants {

        static let outline = "computermouse"
        static let filled = "computermouse.fill"
        static let badge = "exclamationmark.circle.fill"
        static let pointSize: CGFloat = 15
        static let badgeScale: CGFloat = 0.55
    }

    static func glyph(for state: IconState) -> NSImage {
        switch state {
        case .idle:
            symbol(Constants.outline)
        case .holding:
            symbol(Constants.filled)
        case .error:
            badged(symbol(Constants.outline))
        }
    }

    static func symbol(_ name: String) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: Constants.pointSize, weight: .regular)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) ?? NSImage()
        image.isTemplate = true
        return image
    }

    /// Punches a hole at the top-right of `base` and draws the badge in it, so the badge stays readable as a template.
    static func badged(_ base: NSImage) -> NSImage {
        let badge = symbol(Constants.badge)
        let side = base.size.height * Constants.badgeScale
        let size = NSSize(width: base.size.width + side / 3, height: base.size.height)
        let badgeRect = NSRect(x: size.width - side, y: size.height - side, width: side, height: side)
        let image = NSImage(size: size, flipped: false) { _ in
            base.draw(in: NSRect(origin: .zero, size: base.size))
            NSGraphicsContext.current?.compositingOperation = .clear
            NSBezierPath(ovalIn: badgeRect.insetBy(dx: -1.5, dy: -1.5)).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            badge.draw(in: badgeRect)
            return true
        }
        image.isTemplate = true
        return image
    }
}
