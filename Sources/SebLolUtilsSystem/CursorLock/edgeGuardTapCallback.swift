import CoreGraphics
import Foundation

/// The C callback of the edge-guard tap: forwards to the context and always returns the event unchanged.
nonisolated func edgeGuardTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?,
) -> Unmanaged<CGEvent>? {
    if let userInfo {
        Unmanaged<EdgeGuardTapContext>.fromOpaque(userInfo).takeUnretainedValue().handle(type: type, event: event)
    }
    return Unmanaged.passUnretained(event)
}
