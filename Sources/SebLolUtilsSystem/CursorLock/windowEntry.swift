import CoreGraphics
import Foundation
import SebLolUtilsCore

/// One `CGWindowListCopyWindowInfo` dictionary as a `WindowEntry`; nil without a PID or bounds. Reads only PID,
/// bounds, layer and alpha (no names, so no Screen Recording permission). A missing alpha counts as visible.
nonisolated func windowEntry(from info: [String: Any]) -> WindowEntry? {
    guard let pid = (info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value,
          let boundsInfo = info[kCGWindowBounds as String] as? NSDictionary,
          let bounds = CGRect(dictionaryRepresentation: boundsInfo as CFDictionary)
    else {
        return nil
    }
    return WindowEntry(
        pid: pid,
        bounds: ScreenRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: bounds.height),
        layer: (info[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 0,
        alpha: (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1,
    )
}
