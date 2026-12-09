import Foundation
import os
import SebLolUtilsCore

/// Hidden debug log (`defaults write io.github.swojtyna.SebLolUtils CursorLockDebugLog -bool true`): every warp the
/// edge guard makes, as CSV, for "the cursor escaped" reports. Recording only appends to memory on the tap thread;
/// `flush()` writes to `~/Library/Logs/<bundle id>/cursor-lock.csv` from the main thread. Off by default.
/// The file is the user's only (0600, folder 0700); past `maxFileBytes` it moves to `cursor-lock.1.csv`, replacing the
/// older one, so the log never takes more than twice the cap.
nonisolated public final class CursorLockWarpLog: Sendable {

    public static let defaultsKey = "CursorLockDebugLog"
    public static let header = "uptime_s,from_x,from_y,to_x,to_y"
    public static let defaultMaxFileBytes = 5_000_000
    private static let maxPending = 10_000

    private let fileURL: URL
    private let maxFileBytes: Int
    private let pending = OSAllocatedUnfairLock<[String]>(initialState: [])

    // MARK: - Lifecycle

    public init(fileURL: URL, maxFileBytes: Int = defaultMaxFileBytes) {
        self.fileURL = fileURL
        self.maxFileBytes = maxFileBytes
    }

    // MARK: - Public

    /// The log when the hidden default is on, else nil.
    public static func make(defaults: UserDefaults, bundleID: String) -> CursorLockWarpLog? {
        guard defaults.bool(forKey: defaultsKey) else {
            return nil
        }
        let logs = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/\(bundleID)", isDirectory: true)
        return CursorLockWarpLog(fileURL: logs.appendingPathComponent("cursor-lock.csv"))
    }

    /// One CSV row; whole points are written without decimals.
    public static func line(uptime: Double, from: ScreenPoint, to: ScreenPoint) -> String {
        let values = [from.x, from.y, to.x, to.y].map { $0.rounded() == $0 ? String(Int($0)) : String($0) }
        return ([String(format: "%.4f", uptime)] + values).joined(separator: ",")
    }

    /// Tap thread: memory only, capped so a forgotten log cannot grow without bound.
    public func record(from location: ScreenPoint, to corrected: ScreenPoint) {
        let row = Self.line(uptime: ProcessInfo.processInfo.systemUptime, from: location, to: corrected)
        pending.withLock { rows in
            if rows.count < Self.maxPending {
                rows.append(row)
            }
        }
    }

    /// Appends the recorded rows to the file (header first when new). Failures are ignored: debug only.
    public func flush() {
        let rows = pending.withLock { rows in
            defer { rows.removeAll() }
            return rows
        }
        guard !rows.isEmpty else {
            return
        }
        write(Data((rows.joined(separator: "\n") + "\n").utf8))
    }
}

// MARK: - Private

nonisolated private extension CursorLockWarpLog {

    func write(_ body: Data) {
        let manager = FileManager.default
        try? manager.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700],
        )
        rotateIfNeeded(adding: body.count)
        guard manager.fileExists(atPath: fileURL.path) else {
            let header = Data((Self.header + "\n").utf8)
            manager.createFile(atPath: fileURL.path, contents: header + body, attributes: [.posixPermissions: 0o600])
            return
        }
        if let handle = try? FileHandle(forWritingTo: fileURL) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: body)
            try? handle.close()
        }
    }

    var olderFileURL: URL {
        fileURL.deletingPathExtension().appendingPathExtension("1").appendingPathExtension(fileURL.pathExtension)
    }

    func rotateIfNeeded(adding count: Int) {
        let manager = FileManager.default
        guard let size = (try? manager.attributesOfItem(atPath: fileURL.path))?[.size] as? Int,
              size + count > maxFileBytes
        else {
            return
        }
        try? manager.removeItem(at: olderFileURL)
        try? manager.moveItem(at: fileURL, to: olderFileURL)
    }
}
