import AppKit
import SebLolUtilsCore

/// The running League client's or match's icon for the status line, from public process metadata (what the Dock
/// shows). Never reads the game's files.
enum LeagueIcon {

    // MARK: - Public

    static func image() -> NSImage? {
        let bundleIDs = [KnownBundleIDs.leagueClient, KnownBundleIDs.gameClient]
        let icon = bundleIDs.lazy
            .compactMap { NSRunningApplication.runningApplications(withBundleIdentifier: $0).first?.icon }
            .first
        guard let copy = icon?.copy() as? NSImage else {
            return nil
        }
        copy.size = NSSize(width: Constants.side, height: Constants.side)
        return copy
    }
}

// MARK: - Private

private extension LeagueIcon {

    enum Constants {

        static let side: CGFloat = 16
    }
}
