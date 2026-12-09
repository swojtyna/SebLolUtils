import AppKit
import SebLolUtilsCore

/// The fields of the "Custom…" dialog, kept between attempts so a rejected entry is not lost.
@MainActor
final class CustomAreaFormView: NSObject {

    let view: NSView
    private let draft: CustomAreaDraft
    private let width: NSTextField
    private let height: NSTextField
    private let display = NSPopUpButton()
    private let centered = NSButton(checkboxWithTitle: "Centered on the display", target: nil, action: nil)
    private let offsetX: NSTextField
    private let offsetY: NSTextField

    // MARK: - Lifecycle

    init(draft: CustomAreaDraft) {
        self.draft = draft
        width = Self.field(draft.width)
        height = Self.field(draft.height)
        offsetX = Self.field(draft.offsetX)
        offsetY = Self.field(draft.offsetY)
        view = NSStackView()
        super.init()
        configure()
    }

    // MARK: - Public

    var firstField: NSView {
        width
    }

    func request() -> Result<CustomAreaRequest, CustomAreaError> {
        let isCentered = centered.state == .on
        let anchor = CustomAreaForm.anchor(isCentered: isCentered, x: offsetX.stringValue, y: offsetY.stringValue)
        return CustomAreaForm.parse(width: width.stringValue, height: height.stringValue).flatMap { size in
            anchor.map { CustomAreaRequest(size: size, displayID: selectedDisplayID, anchor: $0) }
        }
    }
}

// MARK: - Private

private extension CustomAreaFormView {

    var selectedDisplayID: String? {
        let index = display.indexOfSelectedItem
        return draft.displays.indices.contains(index) ? draft.displays[index].id : draft.selectedDisplayID
    }

    static func field(_ value: Double) -> NSTextField {
        let field = NSTextField(string: String(Int(value)))
        field.alignment = .right
        field.widthAnchor.constraint(equalToConstant: 70).isActive = true
        return field
    }

    static func row(_ label: String, _ views: [NSView]) -> NSStackView {
        let title = NSTextField(labelWithString: label)
        title.widthAnchor.constraint(equalToConstant: 70).isActive = true
        return NSStackView(views: [title] + views)
    }

    func configure() {
        display.addItems(withTitles: draft.displays.map(\.name))
        if let index = draft.displays.firstIndex(where: { $0.id == draft.selectedDisplayID }) {
            display.selectItem(at: index)
        }
        centered.state = draft.isCentered ? .on : .off
        centered.target = self
        centered.action = #selector(centeredChanged)
        centeredChanged()
        layOut()
    }

    func layOut() {
        guard let stack = view as? NSStackView else {
            return
        }
        stack.orientation = .vertical
        stack.alignment = .leading
        let points = { NSTextField(labelWithString: "pt") }
        for subview in [
            Self.row("Size:", [width, NSTextField(labelWithString: "×"), height, points()]),
            Self.row("Display:", [display]),
            centered,
            Self.row("Position:", [offsetX, NSTextField(labelWithString: ","), offsetY, points()]),
        ] {
            stack.addArrangedSubview(subview)
        }
        stack.frame = NSRect(x: 0, y: 0, width: 300, height: stack.fittingSize.height)
    }

    @objc func centeredChanged() {
        let isCentered = centered.state == .on
        offsetX.isEnabled = !isCentered
        offsetY.isEnabled = !isCentered
    }
}
