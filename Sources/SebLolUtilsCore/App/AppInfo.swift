/// Build and platform facts for diagnostics. No user names, paths or serials.
public struct AppInfo: Equatable, Sendable {

    public let version: String
    public let build: String
    /// e.g. `Version 26.7 (Build 25H12)`.
    public let osVersion: String
    public let architecture: String

    public init(version: String, build: String, osVersion: String, architecture: String) {
        self.version = version
        self.build = build
        self.osVersion = osVersion
        self.architecture = architecture
    }
}
