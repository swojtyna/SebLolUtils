/// Everything the one-screen welcome window says, as data. Feature titles, order and permissions come from the
/// features' descriptors, so the window and the menu can't drift apart.
public struct WelcomeContent: Equatable, Sendable {

    public let title: String
    public let intro: String
    public let features: [WelcomeFeature]
    /// Where the icon is, and what to do when it is not there.
    public let menuBarHint: String
    public let permissionNote: String
    public let safety: String
    public let openMenuTitle: String
    public let doneTitle: String

    // MARK: - Public

    public static let standard = Self(
        title: "Welcome to SebLolUtils",
        intro: "Small fixes that stop macOS getting in the way of League of Legends. Every option is off until you "
            + "turn it on, and every change is undone when the game ends or the app quits.",
        features: summaries.map(feature),
        menuBarHint: "SebLolUtils lives in the menu bar, at the top right of the screen. No icon? On macOS 26, "
            + "allow it in System Settings → Menu Bar.",
        permissionNote: "A permission is asked for only when you turn that option on.",
        safety: "It never touches game files or memory. Only Restore League Cursor, opt-in, sends a key press.",
        openMenuTitle: "Open Menu",
        doneTitle: "Done",
    )
}

// MARK: - Private

private extension WelcomeContent {

    static let noPermission = "No permission"

    /// In menu order: by group, then as the app registers them.
    static let summaries: [(FeatureDescriptor, String)] = [
        (RawMouseMenuText.descriptor, "No mouse acceleration during a match."),
        (CursorLockMenuText.descriptor, "Keeps the cursor inside the game window."),
        (HotCornersMenuText.descriptor, "No Hot Corner actions for the whole League session."),
        (ShakeToLocateMenuText.descriptor, "The cursor doesn't grow when you flick the mouse."),
        (SystemShortcutsMenuText.descriptor, "Mission Control, Spaces and Spotlight keys pause in a match."),
        (CursorRestoreMenuText.descriptor, "Presses A when the Mac arrow replaces the League cursor."),
    ]

    static func feature(_ entry: (descriptor: FeatureDescriptor, summary: String)) -> WelcomeFeature {
        let permissions = Permission.allCases.filter(entry.descriptor.permissions.contains).map(\.title)
        return WelcomeFeature(
            title: entry.descriptor.title,
            summary: entry.summary,
            permission: permissions.isEmpty ? noPermission : permissions.joined(separator: ", "),
            isExperimental: entry.descriptor.group == .experimental,
        )
    }
}
