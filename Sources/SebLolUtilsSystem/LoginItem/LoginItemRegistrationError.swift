import Foundation

public enum LoginItemRegistrationError: Error, Equatable, LocalizedError {

    /// The app runs from an App Translocation mount; registering would store a path that disappears.
    case appTranslocated

    public var errorDescription: String? {
        switch self {
        case .appTranslocated:
            "Move SebLolUtils to Applications and open it from there."
        }
    }
}
