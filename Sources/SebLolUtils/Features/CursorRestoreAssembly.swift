import SebLolUtilsCore
import SebLolUtilsSystem

/// Builds Restore League Cursor: AppKit cursor probe, CGEvent key poster, button state, its own 4 Hz timer.
enum CursorRestoreAssembly {

    static func make(_ shared: SharedAdapters) -> any Feature {
        CursorRestoreFeature(environment: CursorRestoreEnvironment(
            probe: AppKitCursorProbe(),
            keys: CGEventKeyPoster(),
            buttons: CGEventSourceMouseButtonState(),
            clock: shared.clock,
            timer: DispatchRepeatingTimer(),
            logger: shared.logger(category: "CursorRestore"),
        ))
    }
}
