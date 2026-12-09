import Darwin
import Foundation
import SebLolUtilsCore

/// A feature's `Journal` as one JSON file, `<directory>/<fileName>`, written atomically and readable by the user only:
/// the directory is 0700 and the file is created 0600 (a temporary file opened with that mode, then renamed), so it is
/// never readable by others, not even briefly. A file that cannot be read or decoded, or holds another `Record.currentVersion`, is reported as `.corrupt`
/// (the journal never guesses values from it) and stays in place until the caller calls `moveCorruptAside()`, which
/// renames it to `<fileName>.corrupt-<timestamp>` and deletes older corrupt copies.
public final class JSONFileJournal<Record: JournalRecord>: Journal {

    // MARK: - Properties

    public let fileURL: URL
    private let fileName: String
    private let directory: URL
    private let fileManager: FileManager
    private let now: () -> Date

    // MARK: - Lifecycle

    /// - Parameters:
    ///   - directory: usually `defaultDirectory(bundleID:)`; tests pass a temp dir.
    ///   - fileName: `<feature-id>-recovery.json`; one file per feature.
    public init(
        directory: URL,
        fileName: String,
        fileManager: FileManager = .default,
        now: @escaping () -> Date = Date.init,
    ) {
        self.directory = directory
        self.fileName = fileName
        self.fileManager = fileManager
        self.now = now
        fileURL = directory.appendingPathComponent(fileName, isDirectory: false)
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

    // MARK: - Journal

    public func load() -> JournalLoadResult<Record> {
        guard fileManager.fileExists(atPath: fileURL.path) else { return .none }
        guard let record = try? decode(Data(contentsOf: fileURL)) else { return .corrupt }
        return .record(record)
    }

    public func save(_ record: Record) throws {
        try fileManager.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: directoryPermissions],
        )
        try fileManager.setAttributes([.posixPermissions: directoryPermissions], ofItemAtPath: directory.path)
        try writeOwnerOnly(encode(record))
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

private extension JSONFileJournal {

    var corruptSuffix: String {
        ".corrupt-"
    }

    var directoryPermissions: NSNumber {
        NSNumber(value: 0o700)
    }

    var temporaryFileURL: URL {
        directory.appendingPathComponent(".\(fileName).\(UUID().uuidString).tmp", isDirectory: false)
    }

    /// Writes `data` to a new temporary file created 0600, flushes it, then renames it over the journal file.
    func writeOwnerOnly(_ data: Data) throws {
        let temporary = temporaryFileURL
        let descriptor = open(temporary.path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else {
            throw posixError()
        }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        do {
            try handle.write(contentsOf: data)
            try handle.synchronize()
            try handle.close()
            guard rename(temporary.path, fileURL.path) == 0 else {
                throw posixError()
            }
        } catch {
            try? fileManager.removeItem(at: temporary)
            throw error
        }
    }

    func posixError() -> POSIXError {
        POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
    }

    func removeCorruptCopies() {
        let prefix = fileName + corruptSuffix
        let names = (try? fileManager.contentsOfDirectory(atPath: directory.path)) ?? []
        for name in names where name.hasPrefix(prefix) {
            try? fileManager.removeItem(at: directory.appendingPathComponent(name, isDirectory: false))
        }
    }

    func decode(_ data: Data) throws -> Record? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let record = try decoder.decode(Record.self, from: data)
        // A newer format may mean something we do not understand: treat it like corruption, never guess.
        return record.version == Record.currentVersion ? record : nil
    }

    func encode(_ record: Record) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(record)
    }

    func corruptFileURL() -> URL {
        let stamp = Int(now().timeIntervalSince1970)
        return directory.appendingPathComponent(
            fileName + corruptSuffix + String(stamp),
            isDirectory: false,
        )
    }
}
