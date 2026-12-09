import AppKit
import Darwin
import SebLolUtilsCore

/// `SystemEvents` from `NSWorkspace` sleep/wake and session notifications, plus the boot session id.
/// Selector-based observers are removed automatically when this object goes away.
public final class WorkspaceSystemEvents: NSObject, SystemEvents {

    // MARK: - Properties

    public var onEvent: ((SystemEvent) -> Void)?
    public let bootSessionID: String
    private let workspace: NSWorkspace

    // MARK: - Lifecycle

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
        bootSessionID = Self.readBootSessionID()
        super.init()
        observe()
    }

    // MARK: - SystemEvents

    public func runningBundleIDs() -> Set<String> {
        Set(workspace.runningApplications.filter { !$0.isTerminated }.compactMap(\.bundleIdentifier))
    }
}

// MARK: - Private

private extension WorkspaceSystemEvents {

    func observe() {
        let center = workspace.notificationCenter
        center.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
        center.addObserver(
            self,
            selector: #selector(sessionResigned),
            name: NSWorkspace.sessionDidResignActiveNotification,
            object: nil,
        )
        center.addObserver(
            self,
            selector: #selector(sessionActivated),
            name: NSWorkspace.sessionDidBecomeActiveNotification,
            object: nil,
        )
    }

    @objc func willSleep() { onEvent?(.willSleep) }
    @objc func didWake() { onEvent?(.didWake) }
    @objc func sessionResigned() { onEvent?(.sessionResigned) }
    @objc func sessionActivated() { onEvent?(.sessionActivated) }

    /// `kern.bootsessionuuid` changes on every boot. Fallback: boot time, which also changes per boot.
    static func readBootSessionID() -> String {
        if let uuid = sysctlString("kern.bootsessionuuid") {
            return uuid
        }
        var bootTime = timeval()
        var size = MemoryLayout<timeval>.size
        if sysctlbyname("kern.boottime", &bootTime, &size, nil, 0) == 0 {
            return "boottime-\(bootTime.tv_sec)"
        }
        return "unknown"
    }

    static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var bytes = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &bytes, &size, nil, 0) == 0 else { return nil }
        return stringFromSysctlBytes(bytes)
    }
}
