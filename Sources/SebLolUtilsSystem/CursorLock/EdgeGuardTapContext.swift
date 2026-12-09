import CoreGraphics
import Foundation
import os
import SebLolUtilsCore

/// State the event-tap thread reads: the clamp (locked, written from main), the tap port for re-enabling, and the
/// run loop to stop. Its `handle` runs on the tap thread for every mouse event and must stay cheap: one lock read,
/// one comparison, a warp only when the cursor is outside.
nonisolated final class EdgeGuardTapContext: Sendable {

    private let clamp = OSAllocatedUnfairLock<LockClamp?>(initialState: nil)
    private let handles = OSAllocatedUnfairLock<Handles>(uncheckedState: Handles())
    private let notify: @Sendable (EdgeGuardTapEvent) -> Void
    private let warpLog: CursorLockWarpLog?

    // MARK: - Lifecycle

    /// - Parameters:
    ///   - warpLog: the hidden debug log; nil = off.
    ///   - notify: called on the tap thread; hop to main inside.
    init(warpLog: CursorLockWarpLog?, notify: @escaping @Sendable (EdgeGuardTapEvent) -> Void) {
        self.warpLog = warpLog
        self.notify = notify
    }

    // MARK: - Public

    var port: CFMachPort? {
        handles.withLockUnchecked { $0.port }
    }

    func setClamp(_ newClamp: LockClamp?) {
        clamp.withLock { $0 = newClamp }
    }

    func setPort(_ port: CFMachPort?) {
        handles.withLockUnchecked { $0.port = port }
    }

    func setRunLoop(_ runLoop: CFRunLoop?) {
        handles.withLockUnchecked { $0.runLoop = runLoop }
    }

    func stopRunLoop() {
        if let runLoop = handles.withLockUnchecked({ $0.runLoop }) {
            CFRunLoopStop(runLoop)
        }
    }

    /// Never changes the event: the tap is listen-only and the callback always passes it on as it came.
    func handle(type: CGEventType, event: CGEvent) {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let port {
                CGEvent.tapEnable(tap: port, enable: true)
            }
            notify(.disabled)
            return
        case .leftMouseUp:
            notify(.leftMouseUp)
        default:
            break
        }
        guard let current = clamp.withLock({ $0 }) else {
            return
        }
        let location = ScreenPoint(x: event.location.x, y: event.location.y)
        if let corrected = current.correction(for: location) {
            warpCursor(to: CGPoint(x: corrected.x, y: corrected.y))
            warpLog?.record(from: location, to: corrected)
        }
    }
}

// MARK: - Private

private extension EdgeGuardTapContext {

    nonisolated struct Handles {

        var port: CFMachPort?
        var runLoop: CFRunLoop?
    }
}
