import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem

/// Builds Cursor Lock in Game: listen-only edge-guard tap, window list, cursor, lock area store, "Custom…" dialog,
/// window poll timer. No journal: the feature leaves no system state behind (ADR-015).
enum CursorLockAssembly {

    static func make(_ shared: SharedAdapters) -> any Feature {
        CursorLockFeature(environment: CursorLockEnvironment(
            tap: CGEventEdgeGuardTap(warpLog: CursorLockWarpLog.make(defaults: .standard, bundleID: shared.bundleID)),
            windows: CGWindowListGameWindowSource(),
            cursor: CGCursorPosition(),
            store: UserDefaultsLockAreaStore(defaults: .standard),
            prompt: NSAlertCustomAreaPrompt(),
            timer: DispatchRepeatingTimer(),
            logger: shared.logger(category: "CursorLock"),
        ))
    }
}
