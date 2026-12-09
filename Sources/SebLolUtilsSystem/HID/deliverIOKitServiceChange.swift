/// Hands `change` to the `IOKitServiceWatcher` passed as refcon. Free function so the C callback can call it without
/// capturing context.
nonisolated func deliverIOKitServiceChange(_ change: IOKitServiceChange, to refcon: UnsafeMutableRawPointer?) {
    guard let refcon else { return }
    Unmanaged<IOKitServiceWatcher>.fromOpaque(refcon).takeUnretainedValue().deliver(change)
}
