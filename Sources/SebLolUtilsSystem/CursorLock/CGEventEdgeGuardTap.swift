import CoreGraphics
import Foundation
import SebLolUtilsCore

/// `EdgeGuardTap` over a **listen-only** `CGEventTap` at the HID level on its own thread (ADR-015). It sees mouse
/// moves, drags and the left button's release, never keys; it never modifies, drops or posts events. macOS delivers
/// events only with the Input Monitoring grant (the host gates the feature on it): without it the tap may still be
/// created but stays silent.
public final class CGEventEdgeGuardTap: EdgeGuardTap {

    // MARK: - Properties

    public var onEvent: ((EdgeGuardTapEvent) -> Void)?
    private let warpLog: CursorLockWarpLog?
    private var context: EdgeGuardTapContext?

    public var isRunning: Bool {
        context != nil
    }

    // MARK: - Lifecycle

    /// - Parameter warpLog: the hidden debug log; nil = off.
    public init(warpLog: CursorLockWarpLog? = nil) {
        self.warpLog = warpLog
    }

    // MARK: - EdgeGuardTap

    public func start() -> Bool {
        guard context == nil else {
            return true
        }
        let context = makeContext()
        guard let port = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: Self.mask,
            callback: edgeGuardTapCallback,
            userInfo: Unmanaged.passUnretained(context).toOpaque(),
        ) else {
            return false
        }
        context.setPort(port)
        self.context = context
        Self.runThread(port: port, context: context)
        return true
    }

    public func stop() {
        guard let context else {
            return
        }
        context.setClamp(nil)
        if let port = context.port {
            CGEvent.tapEnable(tap: port, enable: false)
            // Invalidating removes the source, so the thread's run loop also ends if it had not started yet.
            CFMachPortInvalidate(port)
        }
        context.stopRunLoop()
        self.context = nil
        warpLog?.flush()
    }

    public func setClamp(_ clamp: LockClamp?) {
        context?.setClamp(clamp)
    }

    /// Called on every poll tick (main thread): also the moment the debug log is written.
    public func revive() {
        if let port = context?.port, !CGEvent.tapIsEnabled(tap: port) {
            CGEvent.tapEnable(tap: port, enable: true)
        }
        warpLog?.flush()
    }
}

// MARK: - Internal

extension CGEventEdgeGuardTap {

    /// Moves and the three drags (side-button drags too, e.g. push-to-talk); left-up ends a deferred engage.
    static var mask: CGEventMask {
        let types: [CGEventType] = [
            .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged, .leftMouseUp,
        ]
        return types.reduce(into: CGEventMask(0)) { $0 |= CGEventMask(1) << CGEventMask($1.rawValue) }
    }
}

// MARK: - Private

private extension CGEventEdgeGuardTap {

    func makeContext() -> EdgeGuardTapContext {
        EdgeGuardTapContext(warpLog: warpLog) { [weak self] event in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.onEvent?(event) }
            }
        }
    }

    /// The context keeps the port; the thread lives until the port is invalidated or its run loop stopped.
    static func runThread(port: CFMachPort, context: EdgeGuardTapContext) {
        nonisolated(unsafe) let unsafePort = port
        let thread = Thread {
            guard let source = CFMachPortCreateRunLoopSource(nil, unsafePort, 0) else {
                return
            }
            let runLoop = CFRunLoopGetCurrent()
            context.setRunLoop(runLoop)
            CFRunLoopAddSource(runLoop, source, .commonModes)
            CGEvent.tapEnable(tap: unsafePort, enable: true)
            CFRunLoopRun()
            context.setRunLoop(nil)
        }
        thread.name = "SebLolUtils Cursor Lock"
        thread.qualityOfService = .userInteractive
        thread.start()
    }
}
