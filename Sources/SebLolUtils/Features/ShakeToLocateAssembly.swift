import SebLolUtilsCore
import SebLolUtilsSystem

/// Builds Disable Shake to Locate: SkyLight service (dlsym), `shake-to-locate-recovery.json` journal in Application
/// Support (none, so the feature stays off, when that is unavailable), feature.
enum ShakeToLocateAssembly {

    static func make(_ shared: SharedAdapters) -> any Feature {
        ShakeToLocateFeature(
            service: SkyLightFindCursorService(),
            journal: shared.persistentJournalDirectory.map { directory in
                JSONFileJournal<ShakeToLocateRecord>(directory: directory, fileName: "shake-to-locate-recovery.json")
            },
            bootSessionID: shared.systemEvents.child().bootSessionID,
            termination: shared.termination.lease(),
            logger: shared.logger(category: "ShakeToLocate"),
            clock: shared.clock,
        )
    }
}
