import Foundation

/// The hold half of Raw Mouse (raw-mouse.md §3.1): captures each device's value write-ahead, writes -1, re-asserts it
/// when another program changed it, and adopts devices this app wrote earlier this boot.
@MainActor
struct RawMouseHolder {

    private static let rawValue = PointerDevice.rawAcceleration

    let devices: any PointerDeviceService
    let clock: any WallClock
    let logger: any LogSink
    let journal: RawMouseJournal

    // MARK: - Public

    func hold(_ present: [PointerDevice], in state: inout RawMouseDeviceState) {
        var failed = false
        for device in present where !hold(device, in: &state) {
            failed = true
        }
        state.lastHoldFailed = failed
    }
}

// MARK: - Private

private extension RawMouseHolder {

    var now: Date {
        clock.now
    }

    /// Returns false when writing -1 failed.
    func hold(_ device: PointerDevice, in state: inout RawMouseDeviceState) -> Bool {
        guard let current = devices.acceleration(of: device.id) else {
            return true
        }
        if let index = state.heldIndex(of: device.id) {
            return reassert(at: index, current: current, in: &state)
        }
        return capture(device, current: current, in: &state)
    }

    /// A device without an entry: capture its value (write-ahead, then -1), adopt it, or leave it to the user.
    func capture(_ device: PointerDevice, current: Int32, in state: inout RawMouseDeviceState) -> Bool {
        guard !state.ignored.contains(device.id) else {
            return true
        }
        guard current != Self.rawValue else {
            adoptOrIgnore(device.id, in: &state)
            return true
        }
        guard state.backoff.canAttempt(device.id, at: now) else {
            return false
        }
        state.held.append(makeEntry(for: device, original: current))
        return persistThenWriteRaw(device.id, in: &state)
    }

    /// A held device read `current`: if someone changed it, adopt the value and write -1 again (unless in conflict).
    func reassert(at index: Int, current: Int32, in state: inout RawMouseDeviceState) -> Bool {
        guard current != Self.rawValue, !state.conflicts.isConflicted(state.held[index].deviceID) else {
            return true
        }
        if case .stop(let before) = state.conflicts.registerRewrite(of: state.held[index], at: now) {
            if let before {
                state.held[index] = before
                state.written.update(before)
                journal.write(state.recordEntries)
            }
            logger.log(.info, "Raw Mouse: another writer keeps changing a device; stopped rewriting it")
            return true
        }
        state.held[index].original = current
        state.held[index].globalAtCapture = devices.systemAcceleration()
        return persistThenWriteRaw(state.held[index].deviceID, in: &state)
    }

    /// A device at -1 with no entry: ours if this app wrote it this boot (re-adopt its last entry), else the user's.
    func adoptOrIgnore(_ id: PointerDeviceID, in state: inout RawMouseDeviceState) {
        guard let entry = state.written.entry(for: id) else {
            state.ignored.insert(id)
            return
        }
        state.held.append(entry)
        state.written.wrote(entry)
        journal.write(state.recordEntries)
    }

    /// Write-ahead: the record holds the entry before the HID write. When the write reports failure the device is read
    /// again: at -1 it landed after all; unreadable keeps the entry (it may be ours); any other value drops it.
    func persistThenWriteRaw(_ id: PointerDeviceID, in state: inout RawMouseDeviceState) -> Bool {
        guard journal.write(state.recordEntries) else {
            state.removeHeld(id)
            state.backoff.recordFailure(of: id, at: now)
            return false
        }
        if let index = state.heldIndex(of: id) {
            state.written.wrote(state.held[index])
        }
        let current = writeRaw(id)
        guard current != Self.rawValue else {
            state.backoff.recordSuccess(of: id)
            return true
        }
        writeFailed(id, current: current, in: &state)
        return false
    }

    /// Unreadable after the failed write keeps the entry (it may be ours); a real value drops it.
    func writeFailed(_ id: PointerDeviceID, current: Int32?, in state: inout RawMouseDeviceState) {
        if state.backoff.recordFailure(of: id, at: now) {
            logger.log(.error, "Raw Mouse: writing -1 failed; retrying with backoff")
        }
        if current != nil {
            state.removeHeld(id)
            state.written.settled(id)
            journal.write(state.recordEntries)
        }
    }

    /// The value after writing -1: -1 when it landed, even if the write reported failure.
    func writeRaw(_ id: PointerDeviceID) -> Int32? {
        devices.setAcceleration(Self.rawValue, of: id) ? Self.rawValue : devices.acceleration(of: id)
    }

    func makeEntry(for device: PointerDevice, original: Int32) -> HeldDevice {
        HeldDevice(
            registryID: device.id.registryID,
            key: device.accelerationKey,
            original: original,
            globalAtCapture: devices.systemAcceleration(),
            vendorID: device.vendorID,
            productID: device.productID,
        )
    }
}
