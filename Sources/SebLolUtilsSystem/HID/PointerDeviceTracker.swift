import SebLolUtilsCore

/// Turns HID enumerations and IOKit terminations into device events (ADR-006). An empty enumeration
/// (`IOHIDEventSystemClientCopyServices` nil or settling) is unknown and emits nothing. A missing device is `.removed`
/// only on an IOKit termination of its service, or, when terminations cannot be mapped to registry ids (polling, or an
/// unmapped termination), after it is absent from `MissedScanCounter.limit` non-empty enumerations in a row.
nonisolated struct PointerDeviceTracker {

    /// Polling mode: no terminations arrive, so misses always count.
    var alwaysCountsMisses: Bool
    private(set) var known: [PointerDevice]
    private var misses = MissedScanCounter()
    private var unmappedTermination = false

    // MARK: - Lifecycle

    init(known: [PointerDevice] = [], alwaysCountsMisses: Bool = false) {
        self.known = known
        self.alwaysCountsMisses = alwaysCountsMisses
    }

    // MARK: - Internal

    /// IOKit terminated services: `registryIDs` it could identify, `unmapped` when some it could not.
    mutating func terminated(registryIDs: [UInt64], unmapped: Bool) -> [PointerDeviceEvent] {
        if unmapped {
            unmappedTermination = true
        }
        let ids = Set(registryIDs)
        let gone = known.filter { ids.contains($0.id.registryID) }.map(\.id)
        forget(gone)
        return gone.map(PointerDeviceEvent.removed)
    }

    /// A fresh enumeration: removals by missed scans (when they count), then additions in list order.
    mutating func scanned(_ devices: [PointerDevice]) -> [PointerDeviceEvent] {
        guard !devices.isEmpty else {
            return []
        }
        let present = Set(devices.map(\.id))
        let knownIDs = Set(known.map(\.id))
        let added = devices.filter { !knownIDs.contains($0.id) }
        let missing = known.filter { !present.contains($0.id) }
        let gone = alwaysCountsMisses || unmappedTermination
            ? misses.record(scan: present, tracked: known.map(\.id))
            : []
        let goneIDs = Set(gone)
        known = devices + missing.filter { !goneIDs.contains($0.id) }
        if missing.isEmpty {
            unmappedTermination = false
            misses = MissedScanCounter()
        }
        gone.forEach { misses.forget($0) }
        return gone.map(PointerDeviceEvent.removed) + added.map(PointerDeviceEvent.added)
    }
}

// MARK: - Private

nonisolated private extension PointerDeviceTracker {

    mutating func forget(_ ids: [PointerDeviceID]) {
        let gone = Set(ids)
        known.removeAll { gone.contains($0.id) }
        ids.forEach { misses.forget($0) }
    }
}
