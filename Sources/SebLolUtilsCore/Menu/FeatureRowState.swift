/// One feature as the menu shows it.
public struct FeatureRowState: Equatable, Sendable {

    public let descriptor: FeatureDescriptor
    /// The user's wish (settings), kept even while the feature fails or waits.
    public let isEnabled: Bool
    public let presentation: FeaturePresentation
    /// Declared permissions not granted yet, in `Permission.allCases` order. The feature stays released until empty.
    public let missingPermissions: [Permission]

    public init(
        descriptor: FeatureDescriptor,
        isEnabled: Bool,
        presentation: FeaturePresentation = FeaturePresentation(),
        missingPermissions: [Permission] = [],
    ) {
        self.descriptor = descriptor
        self.isEnabled = isEnabled
        self.presentation = presentation
        self.missingPermissions = missingPermissions
    }

    // MARK: - Public

    /// On, but held back until the user grants a permission.
    public var isWaitingForPermission: Bool {
        isEnabled && !missingPermissions.isEmpty
    }
}
