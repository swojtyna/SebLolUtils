/// Why "Custom…" input was rejected. `message` is shown in the dialog.
public enum CustomAreaError: Error, Equatable, Sendable {

    case notANumber
    case tooSmall
    case badOffset

    // MARK: - Public

    public var message: String {
        switch self {
        case .notANumber:
            "Enter the width and height as whole numbers."
        case .tooSmall:
            "The area must be at least 200 × 200 pt."
        case .badOffset:
            "Enter the position as whole points from the display's top-left corner."
        }
    }
}
