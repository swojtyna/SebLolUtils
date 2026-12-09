/// What a menu item does when clicked. The app layer maps each case to a controller or service call.
public enum MenuAction: Equatable, Sendable, CaseIterable {

    case toggleRawMouse
    case toggleLaunchAtLogin
    case restoreNow
    case retry
    case openLoginItemsSettings
    case copyDiagnostics
    case about
    case quit
}
