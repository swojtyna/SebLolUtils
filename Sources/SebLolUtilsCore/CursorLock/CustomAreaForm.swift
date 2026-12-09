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
}

// MARK: - Private

private extension CustomAreaForm {

    static func number(_ text: String) -> Double? {
        let digits = text.trimmingCharacters(in: .whitespaces)
        return Int(digits).map(Double.init)
    }
}
