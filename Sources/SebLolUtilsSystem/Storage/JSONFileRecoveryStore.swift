import Foundation
import SebLolUtilsCore

/// `RecoveryStore` as one JSON file, `<directory>/raw-mouse-recovery.json`, written atomically, readable by the user
/// only (0600). A file that cannot be read or decoded is reported as `.corrupt` (the store never guesses values from
/// it) and stays in place until the caller calls `moveCorruptAside()`, which renames it to `…json.corrupt-<timestamp>`
/// and deletes older corrupt copies.
public final class JSONFileRecoveryStore: RecoveryStore {

    // MARK: - Properties

    public let fileURL: URL
    private let directory: URL
    private let fileManager: FileManager
    private let now: () -> Date

    // MARK: - Lifecycle

    /// - Parameter directory: usually `defaultDirectory(bundleID:)`; tests pass a temp dir.
    public init(directory: URL, fileManager: FileManager = .default, now: @escaping () -> Date = Date.init) {
        self.directory = directory
        self.fileManager = fileManager
        self.now = now
        fileURL = directory.appendingPathComponent(Constants.fileName, isDirectory: false)
    }

    /// `~/Library/Application Support/<bundleID>`, resolved by `FileManager` (no hard-coded user paths).
    public static func defaultDirectory(bundleID: String, fileManager: FileManager = .default) throws -> URL {
        let base = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: false,
        )
        return base.appendingPathComponent(bundleID, isDirectory: true)
    }

    // MARK: - RecoveryStore

    public func load() -> RecoveryLoadResult {
        guard fileManager.fileExists(atPath: fileURL.path) else { return .none }
        guard let record = try? decode(Data(contentsOf: fileURL)) else { return .corrupt }
        return .record(record)
    }

    public func save(_ record: RecoveryRecord) throws {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try encode(record).write(to: fileURL, options: .atomic)
        try fileManager.setAttributes([.posixPermissions: Constants.permissions], ofItemAtPath: fileURL.path)
    }

    public func clear() throws {
        guard fileManager.fileExists(atPath: fileURL.path) else { return }
        try fileManager.removeItem(at: fileURL)
    }

    /// Renames the record to `…json.corrupt-<timestamp>` and deletes older corrupt copies, so only the newest is kept.
    /// If the rename fails the file is removed instead, so the same garbage cannot block every launch; throws only
    /// when neither worked. No-op when there is no record.
    public func moveCorruptAside() throws {
        guard fileManager.fileExists(atPath: fileURL.path) else { return }
        let target = corruptFileURL()
        removeCorruptCopies()
        if (try? fileManager.moveItem(at: fileURL, to: target)) == nil {
            try fileManager.removeItem(at: fileURL)
        }
    }
}

// MARK: - Private

private extension JSONFileRecoveryStore {

    enum Constants {
        static let fileName = "raw-mouse-recovery.json"
        static let corruptSuffix = ".corrupt-"
        static let permissions = NSNumber(value: 0o600)
    }

    func removeCorruptCopies() {
        let prefix = Constants.fileName + Constants.corruptSuffix
        let names = (try? fileManager.contentsOfDirectory(atPath: directory.path)) ?? []
        for name in names where name.hasPrefix(prefix) {
            try? fileManager.removeItem(at: directory.appendingPathComponent(name, isDirectory: false))
        }
    }

    func decode(_ data: Data) throws -> RecoveryRecord? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let record = try decoder.decode(RecoveryRecord.self, from: data)
        // A newer format may mean something we do not understand: treat it like corruption, never guess.
        return record.version == RecoveryRecord.currentVersion ? record : nil
    }

    func encode(_ record: RecoveryRecord) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(record)
    }

    func corruptFileURL() -> URL {
        let stamp = Int(now().timeIntervalSince1970)
        return directory.appendingPathComponent(
            Constants.fileName + Constants.corruptSuffix + String(stamp),
            isDirectory: false,
        )
    }
}
