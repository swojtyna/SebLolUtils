/// Product bundle ids (the same on every Mac, never per-user values).
public enum KnownBundleIDs {

    /// The match client. Only its state drives Raw Mouse.
    public static let gameClient = "com.riotgames.LeagueofLegends.GameClient"
    /// The lobby / launcher client. Shown in the menu only.
    public static let leagueClient = "com.riotgames.LeagueofLegends.LeagueClientUx"
    /// Tools that write pointer acceleration themselves, by display name. Used only for conflict hints.
    public static let pointerTools: [String: String] = [
        "com.lujjjh.LinearMouse": "LinearMouse",
        "io.github.heyitaki.cataclysm": "Cataclysm",
        "jp.plentycom.boa.SteerMouse": "SteerMouse",
        "com.naotanhaocan.BetterMouse": "BetterMouse",
    ]

    // MARK: - Public

    /// Display names of known pointer tools among `running`, sorted.
    public static func suspectedPointerTools(running: Set<String>) -> [String] {
        running.compactMap { pointerTools[$0] }.sorted()
    }
}
