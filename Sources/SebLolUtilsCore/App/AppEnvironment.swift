/// What `AppController` talks to. Built once by the app's composition root.
@MainActor
public struct AppEnvironment {

    public let rawMouse: RawMouseController
    public let game: any GameMonitor
    public let devices: any PointerDeviceService
    public let settings: any SettingsStore
    public let loginItem: any LoginItemService
    public let shell: any AppShell
    public let info: AppInfo

    public init(
        rawMouse: RawMouseController,
        game: any GameMonitor,
        devices: any PointerDeviceService,
        settings: any SettingsStore,
        loginItem: any LoginItemService,
        shell: any AppShell,
        info: AppInfo,
    ) {
        self.rawMouse = rawMouse
        self.game = game
        self.devices = devices
        self.settings = settings
        self.loginItem = loginItem
        self.shell = shell
        self.info = info
    }
}
