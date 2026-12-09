import SebLolUtilsCore
import SebLolUtilsSystem

/// Builds Disable Hot Corners: Dock preferences over CFPreferences, Dock restart by signal, persistent journal
/// (`hotCorners-recovery.json` in Application Support; none, so the feature stays off, when that is unavailable).
enum HotCornersAssembly {

    static func make(_ shared: SharedAdapters) -> any Feature {
        let logger = shared.logger(category: "HotCorners")
        return HotCornersFeature(environment: HotCornersEnvironment(
            corners: CFPreferencesHotCornerService(),
            dock: SignalDockRestarter(logger: logger),
            journal: shared.persistentJournalDirectory.map { directory in
                JSONFileJournal<HotCornersRecord>(
                    directory: directory,
                    fileName: "\(FeatureID.hotCorners.rawValue)-recovery.json",
                )
            },
            termination: shared.termination.lease(),
            logger: logger,
            bootSessionID: shared.systemEvents.child().bootSessionID,
        ))
    }
}
