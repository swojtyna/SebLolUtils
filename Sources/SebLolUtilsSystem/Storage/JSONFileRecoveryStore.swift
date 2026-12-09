import Foundation
import SebLolUtilsCore

/// Raw Mouse's journal: `<directory>/raw-mouse-recovery.json` with `RecoveryRecord` v1, the exact name and format of
/// v0.1, so records written by v0.1 are recovered without a migration.
public typealias JSONFileRecoveryStore = JSONFileJournal<RecoveryRecord>

// MARK: - Lifecycle

public extension JSONFileJournal where Record == RecoveryRecord {

    static var rawMouseFileName: String {
        "raw-mouse-recovery.json"
    }

    convenience init(directory: URL, fileManager: FileManager = .default, now: @escaping () -> Date = Date.init) {
        self.init(directory: directory, fileName: Self.rawMouseFileName, fileManager: fileManager, now: now)
    }
}
