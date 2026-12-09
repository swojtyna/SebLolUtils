import SebLolUtilsCore
import SebLolUtilsSystem

/// Builds Raw Mouse in Game: IOHID device service, v0.1 journal (`raw-mouse-recovery.json`), controller, adapter.
enum RawMouseAssembly {

    static func make(_ shared: SharedAdapters) -> any Feature {
        let devices = IOHIDPointerDeviceService(log: shared.logger(category: "HID"))
        let controller = RawMouseController(environment: RawMouseEnvironment(
            devices: devices,
            game: shared.game,
            system: shared.systemEvents.child(),
            journal: JSONFileJournal<RecoveryRecord>(
                directory: shared.journalDirectory,
                fileName: RawMouseJournal.fileName,
            ),
            clock: shared.clock,
            timer: DispatchRepeatingTimer(),
            termination: shared.termination.lease(),
            logger: shared.logger(category: "RawMouse"),
        ))
        return RawMouseFeature(controller: controller, devices: devices)
    }
}
