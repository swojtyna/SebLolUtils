/// An alert shown before a risky feature is turned on for the first time: Turn On or Cancel. Once confirmed it is
/// never shown again for that feature.
public struct EnableConfirmation: Equatable, Sendable {

    public let title: String
    public let message: String
    public let confirmTitle: String
    public let cancelTitle: String

    public init(title: String, message: String, confirmTitle: String, cancelTitle: String) {
        self.title = title
        self.message = message
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
    }
}
