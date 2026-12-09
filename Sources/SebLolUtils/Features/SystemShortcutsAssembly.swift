import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem

/// Builds Block System Shortcuts (with its own re-check timer), or nothing when this macOS lacks the private hot key calls (the option is hidden,
/// ADR-019).
enum SystemShortcutsAssembly {

    static func make(_ shared: SharedAdapters) -> [any Feature] {
        guard let functions = SymbolicHotKeyFunctions.resolve() else {
            shared.logger(category: "SystemShortcuts").log(.info, "Symbolic hot key calls missing; option hidden")
            return []
        }
        let feature = SystemShortcutsFeature(environment: SystemShortcutsEnvironment(
            hotKeys: CGSSymbolicHotKeyService(functions: functions),
            groups: UserDefaultsShortcutGroupStore(defaults: .standard),
            journal: JSONFileJournal<SystemShortcutsRecord>(
                directory: shared.journalDirectory,
                fileName: "system-shortcuts-recovery.json",
            ),
            bootSessionID: shared.systemEvents.child().bootSessionID,
            termination: shared.termination.lease(),
            logger: shared.logger(category: "SystemShortcuts"),
            clock: shared.clock,
            timer: DispatchRepeatingTimer(),
        ))
        return [feature]
    }
}
