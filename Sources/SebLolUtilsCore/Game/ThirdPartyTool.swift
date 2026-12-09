/// Another app that changes input or the menu bar and may explain odd behavior. Recognized by bundle id, or by the
/// end of its executable path when it runs without a bundle. Detection only: this app never talks to it.
public struct ThirdPartyTool: Equatable, Sendable {

    public let name: String
    public let bundleIDs: Set<String>
    /// Ends of executable paths, e.g. "/lot_macOS/lot", for tools without a bundle id.
    public let executableSuffixes: [String]
    /// Writes pointer acceleration or rewrites mouse events, so it can fight Raw Mouse.
    public let affectsPointer: Bool

    public init(name: String, bundleIDs: Set<String>, executableSuffixes: [String] = [], affectsPointer: Bool) {
        self.name = name
        self.bundleIDs = bundleIDs
        self.executableSuffixes = executableSuffixes
        self.affectsPointer = affectsPointer
    }

    // MARK: - Public

    public func isRunning(in snapshot: ProcessSnapshot) -> Bool {
        !bundleIDs.isDisjoint(with: snapshot.bundleIDs)
            || snapshot.executablePaths.contains { path in executableSuffixes.contains { path.hasSuffix($0) } }
    }
}
