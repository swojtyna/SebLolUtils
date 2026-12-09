/// The release half of Raw Mouse (raw-mouse.md §3.2): gives every held entry its value back where the device still
/// reads -1, never clobbering a value someone else set, and restores devices this app wrote whose entry was dropped.
@MainActor
struct RawMouseRestorer {

    private static let rawValue = PointerDevice.rawAcceleration

    let devices: any PointerDeviceService
    let logger: any LogSink
    let journal: RawMouseJournal

    // MARK: - Public

    /// Restores held entries, and present devices this app wrote whose entry was dropped (they come back at -1).
    func release(_ present: [PointerDevice], in state: inout RawMouseDeviceState) {
        let before = state.recordEntries
        state.held += state.written.awaitingRestore(present: present.map(\.id), held: state.heldIDs)
        var remaining: [HeldDevice] = []
        for entry in state.held {
            if restore(entry) {
                state.written.settled(entry.deviceID)
            } else {
                remaining.append(entry)
            }
        }
        state.held = remaining
        if state.recordEntries != before {
            journal.write(state.recordEntries)
        }
        if state.held.isEmpty {
            state.resetSession()
        }
    }
}

// MARK: - Private

private extension RawMouseRestorer {

    /// Returns true when the entry can be dropped: restored, or the value is no longer ours (never clobber).
    func restore(_ entry: HeldDevice) -> Bool {
        let id = entry.deviceID
        guard let current = devices.acceleration(of: id) else {
            // Unreadable (HID down after wake): keep it; `dropGone` decides when the device is really gone.
            return false
        }
        guard current == Self.rawValue else {
            return true
        }
        guard let value = restoreValue(for: entry, system: devices.systemAcceleration()) else {
            logger.log(.error, "Raw Mouse: no safe value to restore; leaving the device alone")
            return true
        }
        guard devices.setAcceleration(value, of: id) else {
            logger.log(.error, "Raw Mouse: restore write failed; will retry")
            return false
        }
        return true
    }
}
