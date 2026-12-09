/// One feature as the menu shows it.
public struct FeatureRowState: Equatable, Sendable {

    public let descriptor: FeatureDescriptor
    /// The user's wish (settings), kept even while the feature fails or waits.
    public let isEnabled: Bool
    public let presentation: FeaturePresentation
    /// Declared permissions not granted yet, in `Permission.allCases` order. The feature stays released until empty.
    public let missingPermissions: [Permission]
    /// The part of `missingPermissions` already granted in System Settings that takes effect only after a relaunch.
    public let relaunchPermissions: [Permission]
    /// The part of `missingPermissions` still denied a while after the user went to System Settings for it: likely an
    /// entry left over from an older build.
    public let stalePermissions: [Permission]

    public init(
        descriptor: FeatureDescriptor,
        isEnabled: Bool,
        presentation: FeaturePresentation = FeaturePresentation(),
        missingPermissions: [Permission] = [],
        relaunchPermissions: [Permission] = [],
        stalePermissions: [Permission] = [],
    ) {
        self.descriptor = descriptor
        self.isEnabled = isEnabled
        self.presentation = presentation
        self.missingPermissions = missingPermissions
        self.relaunchPermissions = relaunchPermissions
        self.stalePermissions = stalePermissions
    }

    // MARK: - Public

    /// On, but held back until the user grants a permission.
    public var isWaitingForPermission: Bool {
        isEnabled && !missingPermissions.isEmpty
    }

    /// On, and every missing permission is granted already; a relaunch finishes it.
    public var isWaitingForRelaunch: Bool {
        isWaitingForPermission && missingPermissions.allSatisfy(relaunchPermissions.contains)
    }
}
