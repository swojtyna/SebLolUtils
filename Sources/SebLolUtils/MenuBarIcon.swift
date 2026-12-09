import AppKit
import SebLolUtilsCore

/// Template glyphs for the status item (menu-ux.md §4, ADR-021): idle outline while nothing is changed, filled while
/// a feature changes the system, outline with a badge when something needs attention. Drawn from
/// `MenuBar{Idle,Active,Attention}{,@2x}.png` in the resources directory (the .app's `Contents/Resources`, copied by
/// `scripts/bundle.sh`); SF Symbols when they are not there (`swift run` dev builds).
enum MenuBarIcon {

    // MARK: - Public

    /// - Parameter resources: where the PNGs live; the previews pass the repository's `Resources/MenuBar`.
    static func image(for state: IconState, resources: URL? = Bundle.main.resourceURL) -> NSImage {
        let image = bundled(state, in: resources) ?? glyph(for: state)
        image.accessibilityDescription = accessibilityLabel(for: state)
        return image
    }

    static func accessibilityLabel(for state: IconState) -> String {
        switch state {
        case .idle:
            "SebLolUtils"
        case .holding:
            "SebLolUtils, active"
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

    static func fileName(for state: IconState) -> String {
        switch state {
        case .idle:
            "MenuBarIdle"
        case .holding:
            "MenuBarActive"
        case .error:
            "MenuBarAttention"
        }
    }

    /// The 1x PNG sets the size in points; the @2x one, when present, is added as a second representation.
    static func bundled(_ state: IconState, in directory: URL?) -> NSImage? {
        guard let directory else {
            return nil
        }
        let name = fileName(for: state)
        let base = directory.appendingPathComponent("\(name).png", isDirectory: false)
        guard let standard = bitmap(at: base) else {
            return nil
        }
        let size = NSSize(width: standard.pixelsWide, height: standard.pixelsHigh)
        let image = NSImage(size: size)
        standard.size = size
        image.addRepresentation(standard)
        let retinaURL = directory.appendingPathComponent("\(name)@2x.png", isDirectory: false)
        if let retina = bitmap(at: retinaURL) {
            retina.size = size
            image.addRepresentation(retina)
        }
        image.isTemplate = true
        return image
    }

    static func bitmap(at url: URL) -> NSBitmapImageRep? {
        (try? Data(contentsOf: url)).flatMap(NSBitmapImageRep.init(data:))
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
