import SebLolUtilsCore
import SebLolUtilsSystem

/// Builds Disable Shake to Locate: SkyLight service (dlsym), `shake-to-locate-recovery.json` journal, feature.
enum ShakeToLocateAssembly {

    static func make(_ shared: SharedAdapters) -> any Feature {
        ShakeToLocateFeature(
            service: SkyLightFindCursorService(),
            journal: JSONFileJournal<ShakeToLocateRecord>(
                directory: shared.journalDirectory,
                fileName: "shake-to-locate-recovery.json",
            ),
            bootSessionID: shared.systemEvents.child().bootSessionID,
            termination: shared.termination.lease(),
            logger: shared.logger(category: "ShakeToLocate"),
            clock: shared.clock,
        )
    }
}
