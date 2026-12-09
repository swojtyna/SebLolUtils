import IOKit

/// Releases every service left in an IOKit notification iterator. A matching notification is armed only after its
/// iterator has been emptied once. Free function so the C callback can call it without capturing `Self`.
nonisolated func drainIOIterator(_ iterator: io_iterator_t) {
    var service = IOIteratorNext(iterator)
    while service != 0 {
        IOObjectRelease(service)
        service = IOIteratorNext(iterator)
    }
}
