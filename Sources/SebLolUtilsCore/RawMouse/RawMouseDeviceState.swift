/// What Raw Mouse knows about the devices between reconciles: the held entries, devices left to the user, every write
/// this boot and the per-device trackers. Plain state with small bookkeeping steps; `RawMouseHolder` and
/// `RawMouseRestorer` run the rules on it, `RawMouseController` owns it.
struct RawMouseDeviceState {

    // MARK: - Properties

    var held: [HeldDevice] = []
    /// Devices that already read -1 with no record: the user's own choice, never touched this session.
    var ignored: Set<PointerDeviceID> = []
    /// Every device this app wrote -1 to this boot. Such a device reading -1 without an entry is ours, never the user's.
    var written = WriteLedger()
    var conflicts = ConflictTracker()
    var missedScans = MissedScanCounter()
    var backoff = WriteRetryBackoff()
    var lastHoldFailed = false

    /// Held entries plus dropped devices that may still be at -1 (missed scans): what the journal must hold.
    var recordEntries: [HeldDevice] {
        held + written.recordedEntries(excluding: heldIDs)
    }

    var heldIDs: Set<PointerDeviceID> {
        Set(held.map(\.deviceID))
    }

    // MARK: - Public

    func heldIndex(of id: PointerDeviceID) -> Int? {
        held.firstIndex { $0.registryID == id.registryID }
    }

    /// Launch recovery found entries from this boot: they are held and count as written by this app.
    mutating func adoptRecovered(_ entries: [HeldDevice]) {
        held = entries
        held.forEach { written.wrote($0) }
    }

    mutating func removeHeld(_ id: PointerDeviceID) {
        held.removeAll { $0.registryID == id.registryID }
        conflicts.forget(id)
        missedScans.forget(id)
    }

    /// Only a `.removed` event proves a device is gone. Returns true when the journal must be saved again.
    mutating func deviceRemoved(_ id: PointerDeviceID) -> Bool {
        guard heldIndex(of: id) != nil else {
            return false
        }
        removeHeld(id)
        written.lostTrack(of: id, keepInRecord: false)
        return true
    }

    /// Drops held entries missing from three non-empty scans in a row; an empty scan proves nothing. Returns true when
    /// the journal must be saved again.
    mutating func dropGone(present: Set<PointerDeviceID>) -> Bool {
        if !present.isEmpty {
            ignored.formIntersection(present)
        }
        let gone = missedScans.record(scan: present, tracked: held.map(\.deviceID))
        for id in gone {
            removeHeld(id)
            written.lostTrack(of: id, keepInRecord: true)
        }
        return !gone.isEmpty
    }

    /// Forgets a write failure, conflicts and the user's devices, so the next hold starts fresh.
    mutating func resetSession() {
        ignored.removeAll()
        conflicts.reset()
        backoff.reset()
        lastHoldFailed = false
    }
}
