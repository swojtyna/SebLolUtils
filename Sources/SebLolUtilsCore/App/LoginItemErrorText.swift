import Foundation

/// A failed `register()`/`unregister()` as a short menu subtitle: the error's first sentence, at most `maxLength`
/// characters (an ellipsis marks a cut).
public enum LoginItemErrorText {

    public static let maxLength = 60

    // MARK: - Public

    public static func short(_ error: any Error) -> String {
        short(error.localizedDescription)
    }

    public static func short(_ description: String) -> String {
        let trimmed = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let firstSentence = trimmed.range(of: ". ").map { String(trimmed[..<$0.lowerBound]) + "." } ?? trimmed
        guard firstSentence.count > maxLength else {
            return firstSentence
        }
        return String(firstSentence.prefix(maxLength - 1)).trimmingCharacters(in: .whitespaces) + "…"
    }
}
