import Foundation
import SebLolUtilsCore

/// Reads every permission in a fresh process: runs the app's own executable with `PermissionProbe.commandLineFlag`
/// and parses one `PermissionProbe` per output line. macOS answers a process's TCC reads once, so only a new process
/// sees a grant made after launch (.ai/research/permissions.md); Karabiner-Elements checks its permissions the same
/// way (`permission_checker.hpp` launches its core service with `permission-check`). The child inherits this app's
/// identity, never prompts and exits at once. Runs off the main thread (the reads block on tccd); a child that hangs is
/// killed after `timeout`, and any failure delivers no probes.
public final class FreshProcessPermissionReader: Sendable {

    private let executable: URL?
    private let timeout: TimeInterval
    private let queue = DispatchQueue(label: "SebLolUtils permission check", qos: .utility)

    // MARK: - Lifecycle

    /// - Parameter executable: nil = never reads (no probes).
    public init(executable: URL? = Bundle.main.executableURL, timeout: TimeInterval = 3) {
        self.executable = executable
        self.timeout = timeout
    }

    // MARK: - Public

    /// The probes in `output`, ignoring every line that is not one.
    nonisolated public static func probes(in output: String) -> [PermissionProbe] {
        output.split(whereSeparator: \.isNewline).compactMap { PermissionProbe(line: String($0)) }
    }

    /// `completion` runs on the main thread.
    public func read(_ completion: @escaping @MainActor ([PermissionProbe]) -> Void) {
        queue.async { [executable, timeout] in
            let probes = executable.map { Self.run($0, timeout: timeout) } ?? []
            DispatchQueue.main.async {
                MainActor.assumeIsolated { completion(probes) }
            }
        }
    }
}

// MARK: - Private

private extension FreshProcessPermissionReader {

    nonisolated static func run(_ executable: URL, timeout: TimeInterval) -> [PermissionProbe] {
        let process = Process()
        process.executableURL = executable
        process.arguments = [PermissionProbe.commandLineFlag]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return []
        }
        killIfRunning(process, after: timeout)
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationReason == .exit, process.terminationStatus == 0 else {
            return []
        }
        return probes(in: String(bytes: data, encoding: .utf8) ?? "")
    }

    nonisolated static func killIfRunning(_ process: Process, after timeout: TimeInterval) {
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout) {
            if process.isRunning {
                process.terminate()
            }
        }
    }
}
