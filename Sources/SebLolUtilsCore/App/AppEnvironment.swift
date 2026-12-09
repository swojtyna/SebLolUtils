/// What `AppController` talks to. Built once by the app's composition root.
@MainActor
public struct AppEnvironment {

    public let features: FeatureHost
    public let settings: any SettingsStore
    public let loginItem: any LoginItemService
    public let shell: any AppShell
    public let info: AppInfo

    public init(
        features: FeatureHost,
        settings: any SettingsStore,
        loginItem: any LoginItemService,
        shell: any AppShell,
        info: AppInfo,
    ) {
        self.features = features
        self.settings = settings
        self.loginItem = loginItem
        self.shell = shell
        self.info = info
    }
}
