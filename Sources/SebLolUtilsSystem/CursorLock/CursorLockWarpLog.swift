import Foundation
import os
import SebLolUtilsCore

/// Hidden debug log (`defaults write io.github.swojtyna.SebLolUtils CursorLockDebugLog -bool true`): every warp the
/// edge guard makes, as CSV, for "the cursor escaped" reports. Recording only appends to memory on the tap thread;
/// `flush()` writes to `~/Library/Logs/<bundle id>/cursor-lock.csv` from the main thread. Off by default.
nonisolated public final class CursorLockWarpLog: Sendable {

    public static let defaultsKey = "CursorLockDebugLog"
    public static let header = "uptime_s,from_x,from_y,to_x,to_y"
    private static let maxPending = 10_000

    private let fileURL: URL
    private let pending = OSAllocatedUnfairLock<[String]>(initialState: [])

    // MARK: - Lifecycle

    public init(fileURL: URL) {
        self.fileURL = fileURL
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
        let manager = FileManager.default
        try? manager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let isNew = !manager.fileExists(atPath: fileURL.path)
        let text = ((isNew ? [Self.header] : []) + rows).joined(separator: "\n") + "\n"
        if isNew {
            try? text.write(to: fileURL, atomically: true, encoding: .utf8)
        } else if let handle = try? FileHandle(forWritingTo: fileURL) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: Data(text.utf8))
            try? handle.close()
        }
    }
}
