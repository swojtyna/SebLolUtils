import IOKit

/// Empties a termination notification iterator like `drainIOIterator`, returning the registry id of each service and
/// whether any could not be read. Free function so the C callback can call it without capturing `Self`.
nonisolated func drainTerminatedRegistryIDs(_ iterator: io_iterator_t) -> IOKitServiceChange {
    var ids: [UInt64] = []
    var unmapped = false
    var service = IOIteratorNext(iterator)
    while service != 0 {
        var id: UInt64 = 0
        if IORegistryEntryGetRegistryEntryID(service, &id) == KERN_SUCCESS {
            ids.append(id)
        } else {
            unmapped = true
        }
        IOObjectRelease(service)
        service = IOIteratorNext(iterator)
    }
    return .terminated(registryIDs: ids, unmapped: unmapped)
}
