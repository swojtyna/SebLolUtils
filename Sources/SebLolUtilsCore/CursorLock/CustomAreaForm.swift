import Foundation

/// Parses the "Custom…" dialog's width and height fields.
public enum CustomAreaForm {

    public static func parse(width: String, height: String) -> Result<CustomAreaSize, CustomAreaError> {
        guard let parsedWidth = number(width), let parsedHeight = number(height) else {
            return .failure(.notANumber)
        }
        guard min(parsedWidth, parsedHeight) >= LockGeometry.minimumSide else {
            return .failure(.tooSmall)
        }
        return .success(CustomAreaSize(width: parsedWidth, height: parsedHeight))
    }

    /// Centered, or the top-left corner in whole, non-negative points from the display's top-left corner.
    public static func anchor(isCentered: Bool, x: String, y: String) -> Result<LockAnchor, CustomAreaError> {
        guard !isCentered else {
            return .success(.centered)
        }
        guard let parsedX = number(x), let parsedY = number(y), parsedX >= 0, parsedY >= 0 else {
            return .failure(.badOffset)
        }
        return .success(.offset(x: parsedX, y: parsedY))
    }
}

// MARK: - Private

private extension CustomAreaForm {

    static func number(_ text: String) -> Double? {
        let digits = text.trimmingCharacters(in: .whitespaces)
        return Int(digits).map(Double.init)
    }
}
