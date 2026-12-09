import SebLolUtilsCore

/// Events that turn the `old` device list into `new`: removals first, then additions, each in list order.
/// A device whose id stays but whose description changed is not reported (identity is the registry id).
nonisolated func pointerDeviceChanges(from old: [PointerDevice], to new: [PointerDevice]) -> [PointerDeviceEvent] {
    let oldIDs = Set(old.map(\.id))
    let newIDs = Set(new.map(\.id))
    let removed = old.filter { !newIDs.contains($0.id) }.map { PointerDeviceEvent.removed($0.id) }
    let added = new.filter { !oldIDs.contains($0.id) }.map { PointerDeviceEvent.added($0) }
    return removed + added
}
