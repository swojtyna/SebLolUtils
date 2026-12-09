/// The single list of third-party tools this app knows about. Copy Diagnostic Info names the running ones; Raw
/// Mouse's conflict hint names the running ones that affect the pointer. Bundle ids are the apps' release ids
/// (from their Info.plist / build settings), the same on every Mac.
public enum ThirdPartyTools {

    public static let all: [ThirdPartyTool] = [
        ThirdPartyTool(name: "LinearMouse", bundleIDs: ["com.lujjjh.LinearMouse"], affectsPointer: true),
        ThirdPartyTool(name: "Cataclysm", bundleIDs: ["io.github.heyitaki.cataclysm"], affectsPointer: true),
        ThirdPartyTool(name: "BetterTouchTool", bundleIDs: ["com.hegenberg.BetterTouchTool"], affectsPointer: true),
        ThirdPartyTool(name: "SteerMouse", bundleIDs: ["jp.plentycom.boa.SteerMouse"], affectsPointer: true),
        ThirdPartyTool(name: "BetterMouse", bundleIDs: ["com.naotanhaocan.BetterMouse"], affectsPointer: true),
        ThirdPartyTool(
            name: "Karabiner-Elements",
            bundleIDs: ["org.pqrs.Karabiner-Elements.Settings", "org.pqrs.Karabiner-Console-User-Server"],
            affectsPointer: false,
        ),
        ThirdPartyTool(name: "lot", bundleIDs: [], executableSuffixes: ["/lot_macOS/lot"], affectsPointer: false),
        ThirdPartyTool(name: "Bartender", bundleIDs: ["com.surteesstudios.Bartender"], affectsPointer: false),
        ThirdPartyTool(name: "Ice", bundleIDs: ["com.jordanbaird.Ice"], affectsPointer: false),
    ]

    // MARK: - Public

    /// Names of every known tool in `snapshot`, in list order.
    public static func running(in snapshot: ProcessSnapshot) -> [String] {
        all.filter { $0.isRunning(in: snapshot) }.map(\.name)
    }

    /// Names of running tools that affect the pointer, sorted.
    public static func suspectedPointerTools(runningBundleIDs: Set<String>) -> [String] {
        all.filter { $0.affectsPointer && $0.isRunning(in: ProcessSnapshot(bundleIDs: runningBundleIDs)) }
            .map(\.name)
            .sorted()
    }
}
