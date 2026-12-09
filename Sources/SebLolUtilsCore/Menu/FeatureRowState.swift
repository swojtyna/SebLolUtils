/// One feature as the menu shows it.
public struct FeatureRowState: Equatable, Sendable {

    public let descriptor: FeatureDescriptor
    /// The user's wish (settings), kept even while the feature fails or waits.
    public let isEnabled: Bool
    public let presentation: FeaturePresentation

    public init(
        descriptor: FeatureDescriptor,
        isEnabled: Bool,
        presentation: FeaturePresentation = FeaturePresentation(),
    ) {
        self.descriptor = descriptor
        self.isEnabled = isEnabled
        self.presentation = presentation
    }
}
