# Research: "Raw mouse in game"

Status: research done 2026-12-09 (macOS 26.7 25G229, Apple Silicon, Xcode SDK 27.0). Nothing was written to HID
while doing it. Every local experiment was read-only (`hidutil ... --get`, `hidutil list`, `ioreg`, `sysctl`,
`nm`, `codesign -d`).

## 0. Facts this design rests on

| # | Fact | Source |
|---|------|--------|
| F1 | LoL 26.24 ignores `OSXMouseAcceleration` (the "Use software mouse" option) on macOS >= 14. The old path saved `HIDMouseAcceleration`, wrote `-1` with `IOHIDSetParameter`, and restored the saved value on exit. | user's disassembly (brief) |
| F2 | Per-device `HIDMouseAcceleration = -1` feels right in game. It is lost on replug, reboot, HID restart, and when the System Settings slider moves. The global value stays at the user's value (98304 = 1.5 in 16.16 = `com.apple.mouse.scaling`). | user test |
| F3 | A negative acceleration value skips the accelerator entirely: `if (_pointerAcceleration < 0) return;` runs **before** the linear-scaling check. So `-1` gives raw 1:1 deltas whatever `HIDUseLinearScalingMouseAcceleration` / `com.apple.mouse.linear` is set to. With the linear flag on and a value >= 0, the tracking speed becomes a constant multiplier (`IOHIDSimpleAccelerator`), not raw. | IOHIDFamily `IOHIDEventSystemPlugIns/IOHIDPointerScrollFilter.cpp` L779-890 (`setupPointerAcceleration`) |
| F4 | Which key a service obeys is chosen by its `HIDPointerAccelerationType` (mice: `HIDMouseAcceleration`, trackpads: `HIDTrackpadAcceleration`). If that is missing it falls back to `HIDMouseAcceleration`, then `HIDPointerAcceleration`. | same file L833-850 |
| F5 | Local read: one mouse service (PrimaryUsagePage 1 / Usage 2, RegistryID 0x100001125) with `HIDPointerAccelerationType = HIDMouseAcceleration`, `HIDMouseAcceleration = 98304`. Global value 98304. The `IOHIDSystem` registry entry shows `HIDMouseAcceleration=98304` and `HIDUseLinearScalingMouseAcceleration=0`. Through hidutil the linear flag reads `(null)`. The same Razer also has a "Headset" service, so matching must use the mouse usage, never the vendor. | `hidutil property --matching mouse --get ...`, `ioreg -r -n IOHIDSystem -l` |
| F6 | `hidutil` has the entitlement `com.apple.private.hid.client.service-protected` and uses `IOHIDEventSystemClientCreateWithType` (SPI) + `IOHIDServiceClientSetProperty`. So "hidutil works without sudo" does **not** prove that an unentitled app can write per device. | `nm -u /usr/bin/hidutil`, `codesign -d --entitlements - /usr/bin/hidutil` |
| F7 | Public SDK (`IOKit/hidsystem/IOHIDEventSystemClient.h`, `IOHIDServiceClient.h`): `IOHIDEventSystemClientCreateSimpleClient`, `...SetProperty/CopyProperty/CopyServices`, `IOHIDServiceClientSetProperty/CopyProperty/GetRegistryID/ConformsTo`. SPI (not in the SDK, exported by IOKit): `IOHIDEventSystemClientCreateWithType`, `...SetMatchingMultiple`, `...RegisterDeviceMatchingBlock`, `IOHIDServiceClientRegisterRemovalBlock`, `...ScheduleWithRunLoop/DispatchQueue`, `...RegisterPropertyChangedCallback`. | SDK headers; linearmouse `Modules/PointerKit/Sources/PointerKitC/include/IOKitSPIMac.h` |
| F8 | Apple's doc on the client types: *Passive* "does not require any entitlements … can be used for querying/setting properties on HID services". *Simple* is "public … a restricted set of properties which they can query/set". cataclysm measured that the simple client cannot read or write the linear flag on macOS 26, but can read and write global `HIDMouseAcceleration`. | IOHIDFamily `HID/Headers/HIDEventSystemClient.h` L25-50; cataclysm `Bridging.h` L7-13 |
| F9 | `IOHIDSetParameter` / `IOHIDGetParameter` have been deprecated since 10.12. They are global only and go through an `io_connect_t` to `IOHIDSystem`. | SDK `IOKit/hidsystem/IOHIDLib.h` L101-106 |

## 1. API decision

| Option | Per device | Hotplug / change events | Status | Verdict |
|---|---|---|---|---|
| **A. IOHIDEventSystemClient in-process** (passive client for services, `IOHIDServiceClientSetProperty`) | yes | yes (SPI device-matching + removal blocks, or public `IOServiceAddMatchingNotification`) | Mostly public; `CreateWithType(.passive)` is SPI but needs no entitlement. LinearMouse and cataclysm ship this with Developer ID / self-signed builds. | **Use it.** |
| B. `IOHIDSetParameter` (what the game did) | no | no | deprecated 10.12 | Reject. Global only: a crash would also overwrite the value we restore from (see 2.4). |
| C. Shell out to `/usr/bin/hidutil` | yes (match `mouse`) | no (would need polling) | Apple-signed and entitled (F6). Verified working for this user. | Keep as a **fallback adapter** (v0.2) if a spike shows the in-process per-device write is refused. Downsides: a process spawn per call, text parsing, no RegistryID matching (`--matching '{"RegistryID":…}'` returned nothing here). |

Recommendation:
- **Write per device, never the global value.** This matches the workaround the user verified (F2). The global
  `HIDMouseAcceleration` and `IOHIDSystem` registry value stay as the user's truth, which makes crash recovery robust
  (we always have a correct value to restore). A leftover `-1` after a hard crash is also fixed by anything the user does
  naturally (replug, slider, reboot). The global route (cataclysm) is simpler but destroys that source of truth on a crash.
- **Device set:** every HID event service that conforms to GenericDesktop/Mouse (1/2) whose
  `HIDPointerAccelerationType` is `HIDMouseAcceleration` or missing. Write the key the service names (F4). Skip
  trackpads and digitizers, and match nothing by vendor (rule 4).
- **Implementation (adapter `IOHIDPointerDeviceService`):**
  - Services come from `IOHIDEventSystemClientCreateWithType(.passive)` with `SetMatchingMultiple([{1,2}])`,
    `RegisterDeviceMatchingBlock`, `IOHIDServiceClientRegisterRemovalBlock` and `ScheduleWithDispatchQueue(.main)`.
    This is the same pattern as linearmouse `PointerDeviceManager.startObservation()` (L105-145).
  - Key devices by `IOHIDServiceClientGetRegistryID` (unique until the next boot).
  - Read the system value from the `IOHIDSystem` registry entry (`IORegistryEntryCreateCFProperty` on
    `IOService:/IOResources/IOHIDSystem`, key `HIDParameters`/`HIDMouseAcceleration`). This is public and has no
    side effects. Fallback: `IOHIDEventSystemClientCopyProperty(simpleClient, "HIDMouseAcceleration")`, then
    `com.apple.mouse.scaling * 65536`.
  - Optionally use the SPI `RegisterPropertyChangedCallback("HIDMouseAcceleration")` for instant slider detection.
    The 2 s reassert tick (2.3) covers it without the SPI.
- **SPI risk:** keep the 5 SPI symbols in one bridging header behind the protocol. If Apple removes them, swap in the
  hidutil adapter. The core does not change.
- **Spike needed before coding the adapter** (it writes HID, so it needs the user's consent): from an ad-hoc-signed
  test binary, check that (1) `IOHIDServiceClientSetProperty(HIDMouseAcceleration, -1)` on a passive-client service
  returns true and reads back `-1`, (2) the same through the public simple client's services (if it works, the SPI
  surface shrinks to the hotplug blocks), (3) the global value stays unchanged. Restore by hand with
  `hidutil property --matching mouse --set '{"HIDMouseAcceleration":<global>}'`.

Out of scope for v0.1: a "linear, keep my tracking speed" mode (set the linear flag instead of `-1`). It needs the
passive client for the flag (cataclysm F8) and a second recovery key, so it waits for v0.2. `-1` is what the game did
and what the user verified.

## 2. State machine

### 2.1 Inputs, level-triggered

The controller keeps a set of inputs and recomputes `desired` on every event. It never toggles on edges.

```
desired = featureEnabled && game.isActive(policy) && !systemSleeping && sessionActive && !terminating
policy .whileFrontmost (default): GameClient running AND frontmost
policy .whileRunning:             GameClient running (any instance)
```

Game detection uses NSWorkspace launch, terminate and activate notifications plus `runningApplications`, keyed on
bundle id `com.riotgames.LeagueofLegends.GameClient`. This reads only public process metadata (rule 2). It is the
game's product id, not a per-Mac value. Default to frontmost so that alt-tabbing to Discord or a browser mid-match
brings back normal acceleration. Writes are cheap, so no debounce is needed.

Every event calls `reconcile()`: `desired ? hold() : release()`. The events are the toggle, game state, device
added/removed, property changed, tick, sleep/wake, session resign/become active, app launch, quit and signal.
Running it twice in a row writes nothing the second time (idempotent).

### 2.2 Per-device record ("held" entry)

```
HeldDevice { id (RegistryID), key ("HIDMouseAcceleration"), original: Int32 (never -1),
             globalAtCapture: Int32?, name/vendor/product (display only) }
```

### 2.3 `hold()`

For each current mouse `d`, with `cur = read(d)`:
1. `cur == nil` (service gone or HID down after wake): skip. The next tick retries.
2. `d` already held:
   - `cur == -1`: nothing to do.
   - `cur != -1`: the user moved the slider, macOS pushed prefs after wake, or another tool wrote. Run the conflict
     check (2.6). If there is no conflict, adopt `cur` as the new `original` (and `globalAtCapture = system()`),
     persist, then write `-1`.
3. `d` not held:
   - `cur != -1`: capture `original = cur` and `globalAtCapture = system()`. **Persist first (write-ahead), then write
     `-1`.** If the write fails, drop the entry, persist again and set status `.writeFailed`.
   - `cur == -1` and the recovery record from this boot has `d`: adopt that entry (we crashed while holding).
   - `cur == -1` and no record: the device is already raw by the user's own choice. Mark it `ignored` for this
     session and never touch or record it.
4. Held devices that are no longer present: drop them from memory and the record. Their per-device value died with
   the service. A replug creates a new service, which step 3 captures from the system value.

The tick runs every **2 s** while holding or while a restore is pending, and is stopped otherwise. No polling happens
when no game is running. The tick plus the device and wake events is the whole reassert strategy. Reads are a few
property copies.

### 2.4 `release()` and the restore value

For each held entry, with `cur = read(d)`:
- `cur == -1` (still ours): write `restoreValue(e)`. On success drop the entry. On failure keep it (status
  `.restorePending`; the tick and the next launch retry).
- `cur != -1`: someone already set a real value (slider, replug, HID restart). Leave it alone and drop the entry.
  Never clobber.
- `cur == nil` (device gone): drop the entry.
- When the record is empty, `store.clear()`.

`restoreValue(e)`:
- `e.original == e.globalAtCapture` (the device just followed the system): use the **current** `system()` if it is
  readable and not -1. This picks up a slider move made during the match even if we never saw it.
- Otherwise use `e.original` (a per-device value someone set on purpose, e.g. LinearMouse).
- If `system()` is unreadable, use `e.original`.

### 2.5 Triggers covered

| Trigger | Handling |
|---|---|
| game ends / crashes | terminate notification, so `desired` becomes false and `release()` runs |
| game loses focus (frontmost policy) | `release()`; `hold()` runs again on re-activation (originals re-captured) |
| toggle off | `release()` at once; state `.off` |
| app quit | `applicationWillTerminate`: `terminating = true`, synchronous `release()` |
| SIGTERM/SIGINT/SIGHUP | `signal(sig, SIG_IGN)` + `DispatchSource.makeSignalSource(queue: .main)`, then the same as quit, then `exit(0)` (cataclysm `CataclysmApp.swift` L907-925) |
| crash / SIGKILL / power loss | the record survives; on next launch see 3.3 |
| sleep / wake | `willSleep`: release (so the login window and other users get normal acceleration). `didWake`: reconcile, which re-holds if the game is still frontmost |
| fast user switch / lock | `sessionDidResignActive`: release; `sessionDidBecomeActive`: reconcile |
| mouse plugged in mid-match | device-added event, then `hold()` captures and writes |
| mouse unplugged mid-match | entry dropped; nothing to restore |
| slider moved mid-match | the value differs from -1 on a tick or property event, so it is adopted and `-1` written again; the restore uses the new value |
| HID restart / wake reset | the value is back to the system value: adopt it (it equals the original) and write `-1` again |
| another tool fighting | 2.6 |

### 2.6 Another tool (LinearMouse, cataclysm, BetterMouse, SteerMouse…)

- Contention detector: if we had to rewrite the **same device more than 3 times in 60 s** (injected clock), stop
  rewriting it. Do not adopt the flapping values as originals. Set status
  `.conflict(deviceName, suspectedApps)`. At release, restore only if the value still reads `-1`.
- Name the suspected apps by checking whether known bundle ids are running (`com.lujjjh.LinearMouse`,
  `io.github.heyitaki.cataclysm`, …). This only adds a hint to the menu text and changes no behaviour.
- A single external write (e.g. LinearMouse applying its own per-device value once) is just adopted. At game end we
  restore *its* value, which is what that tool wants.

### 2.7 Status exposed to the UI

`.off`, `.waitingForGame`, `.active(deviceCount)`, `.conflict(...)`, `.writeFailed`, `.restorePending`.

## 3. Crash safety

### 3.1 Where

`~/Library/Application Support/<bundle id>/raw-mouse-recovery.json`, written with `Data.write(options: .atomic)`
before every HID write that creates or changes held state. The path comes from
`FileManager.urls(for: .applicationSupportDirectory)` (rule 4: no hard-coded paths).

Why not UserDefaults: a file is explicit and atomic, the user can inspect and delete it, and its tests use a temp
dir. It also stays clear of any "reset settings" code that clears the defaults domain (cataclysm needs a special
`recovery.` prefix for exactly that, `PointerAccel.swift` L33-35). The core sees only `RecoveryStore`.

### 3.2 Format

```json
{
  "version": 1,
  "bootSessionID": "A59361EE-67B3-4638-A2DA-C236DB654E79",
  "updatedAt": "2026-12-09T15:10:00Z",
  "target": -1,
  "devices": [
    { "registryID": 4294971685, "key": "HIDMouseAcceleration",
      "original": 98304, "globalAtCapture": 98304,
      "name": "Razer Basilisk V3", "vendorID": 5426, "productID": 153 }
  ]
}
```

`bootSessionID` is `sysctl kern.bootsessionuuid`, read-only, verified present. The vendor and product fields are
display only and never used for matching.

### 3.3 Launch recovery (runs before the menu appears, regardless of the toggle)

1. If the record is missing, do nothing. If the file is unreadable or corrupt, log it, rename it to `.corrupt`, and do
   nothing (never guess a value).
2. If `bootSessionID` differs, the values died with the reboot, so `clear()` without writing anything.
3. Same boot: load the entries as `held` and run `reconcile()`. If the game is still frontmost and the feature is on,
   keep holding with the **recorded** originals (never re-capture `-1`). Otherwise `release()` with the
   still-ours rule (only where `cur == -1`).

### 3.4 Watcher process: not in v0.1

- The cost: cataclysm's KeepAlive LaunchAgent (`packaging/io.github.heyitaki.cataclysm.watch.plist`, plus a legacy
  `~/Library/LaunchAgents` plist with an absolute bundle path, `Watcher.swift` L13-21) brings its own failure modes:
  it relaunched from the Trash, the same binary had to tell the app from the watcher by argv, and registration
  differs between SMAppService and legacy.
- The benefit is small here because the damage is per device and volatile. After a hard crash, `-1` stays only until
  the next launch, replug, slider move or reboot. The menu-bar app normally relaunches at login.
- The v0.1 mitigation: launch recovery (3.3), plus a one-line hint in the About/Help text: "If the mouse feels too
  slow or too fast after a crash, reopen SebLolUtils or replug the mouse."
- If it is ever added: register it with `SMAppService.agent(plistName:)` only while a record exists, unregister it
  when the record clears, and give it no KeepAlive on a successful exit. No legacy plist and no absolute paths.

## 4. Protocols for testable core (all `@MainActor`, synchronous, so each test is far under 0.04 s)

```swift
public struct PointerDeviceID: Hashable, Codable, Sendable { public let registryID: UInt64 }

public struct PointerDevice: Equatable, Sendable {
    public let id: PointerDeviceID
    public let accelerationKey: String      // from HIDPointerAccelerationType, default "HIDMouseAcceleration"
    public let name: String
    public let vendorID: Int?
    public let productID: Int?
}

public enum PointerDeviceEvent: Equatable, Sendable {
    case added(PointerDevice)
    case removed(PointerDeviceID)
    case accelerationChanged                // SPI property callback, optional
}

@MainActor public protocol PointerDeviceService: AnyObject {
    /// Mouse-type services only (GD/Mouse, mouse acceleration type).
    func currentDevices() -> [PointerDevice]
    /// nil = unreadable (service gone, HID down, not a number).
    func acceleration(of id: PointerDeviceID) -> Int32?
    /// true only if the write landed.
    func setAcceleration(_ value: Int32, of id: PointerDeviceID) -> Bool
    /// The user's system-wide value (IOHIDSystem registry / simple client / com.apple.mouse.scaling).
    func systemAcceleration() -> Int32?
    var onEvent: ((PointerDeviceEvent) -> Void)? { get set }
}

public enum GameState: Equatable, Sendable { case notRunning, background, frontmost }

@MainActor public protocol GameMonitor: AnyObject {
    var state: GameState { get }
    var onChange: ((GameState) -> Void)? { get set }
}

public enum SystemEvent: Equatable, Sendable { case willSleep, didWake, sessionResigned, sessionActivated }

@MainActor public protocol SystemEvents: AnyObject {
    var onEvent: ((SystemEvent) -> Void)? { get set }
    var bootSessionID: String { get }
    func runningBundleIDs() -> Set<String>  // for conflict hints only
}

public struct RecoveryRecord: Codable, Equatable, Sendable {
    public var version = 1
    public var bootSessionID: String
    public var updatedAt: Date
    public var target: Int32 = -1
    public var devices: [HeldDevice]
}

public struct HeldDevice: Codable, Equatable, Sendable {
    public let registryID: UInt64
    public let key: String
    public var original: Int32          // invariant: != -1
    public var globalAtCapture: Int32?
    public let name: String
    public let vendorID: Int?
    public let productID: Int?
}

public enum RecoveryLoadResult: Equatable, Sendable { case none, record(RecoveryRecord), corrupt }

public protocol RecoveryStore: AnyObject {
    func load() -> RecoveryLoadResult
    func save(_ record: RecoveryRecord) throws
    func clear() throws
}

public protocol Clock: AnyObject { var now: Date { get } }   // monotonic in prod (ContinuousClock-based)

@MainActor public protocol RepeatingTimer: AnyObject {
    func start(every interval: TimeInterval, _ tick: @escaping @MainActor () -> Void)
    func stop()
    var isRunning: Bool { get }
}

public enum ActivationPolicy: String, Codable, Sendable { case whileFrontmost, whileRunning }

@MainActor public final class RawMouseController {
    public init(devices: PointerDeviceService, game: GameMonitor, system: SystemEvents,
                store: RecoveryStore, clock: Clock, timer: RepeatingTimer,
                policy: ActivationPolicy = .whileFrontmost)
    public func launch()                       // recovery (3.3) + subscribe
    public func setEnabled(_ on: Bool)
    public func shutdown()                     // quit / signal path; synchronous release
    public private(set) var status: RawMouseStatus
}
```

Fakes: `FakePointerDeviceService` (a dictionary `id -> Int32?`, a `failWrites: Set<ID>`, a write log, and
`emit(_:)`), `FakeGameMonitor`, `FakeSystemEvents`, `InMemoryRecoveryStore` (with an operation log so tests can
assert save-before-write ordering), `ManualClock`, and `ManualTimer` with `fire()`. Production adapters
(`IOHIDPointerDeviceService`, `WorkspaceGameMonitor`, `JSONFileRecoveryStore`) stay out of the unit tests, except a
`JSONFileRecoveryStore` round-trip in a temp dir.

## 5. Unit test cases (Given / When / Then)

Notation: mouse M1 at 98304, system 98304, feature on, policy frontmost, unless stated.

1. **Apply on game focus.** Given game notRunning, M1 = 98304. When the game becomes frontmost. Then the store saves `{M1, original 98304}` *before* `set(M1, -1)`, and status is `.active(1)`.
2. **Idempotent.** Given holding M1 = -1. When `reconcile` runs twice (two ticks). Then there are zero writes.
3. **Restore on game end.** Given holding. When the game terminates. Then `set(M1, 98304)`, the store is cleared, and the timer is stopped.
4. **Background policy.** Given holding, policy frontmost. When the game becomes background. Then M1 is restored. When it is frontmost again, `-1` is written again.
5. **whileRunning policy.** Given policy whileRunning, holding. When the game becomes background. Then there are no writes.
6. **Toggle off mid-match.** Given holding. When `setEnabled(false)`. Then M1 is restored and the status is `.off`. Game focus events then write nothing.
7. **Toggle on while the game is already frontmost.** Given feature off and the game frontmost. When `setEnabled(true)`. Then M1 is held at once.
8. **Quit.** Given holding. When `shutdown()`. Then M1 is restored synchronously and the store is cleared.
9. **Never capture -1.** Given M1 = -1 already and no record. When the game becomes frontmost. Then there are no writes, no record, and M1 is marked ignored. When the game ends, there are no writes.
10. **Crash recovery, same boot, game gone.** Given a record `{boot B, M1 original 98304}`, the current boot is B, M1 = -1, game notRunning. When `launch()`. Then `set(M1, 98304)` and the store is cleared.
11. **Crash recovery, reboot.** Given a record with boot A and the current boot B. When `launch()`. Then there are no HID writes and the store is cleared.
12. **Crash recovery while the feature is off.** Given a record (same boot), M1 = -1, feature off. When `launch()`. Then M1 is restored (recovery ignores the toggle).
13. **Crash recovery, game still frontmost.** Given a record (same boot, original 98304), M1 = -1, game frontmost, feature on. When `launch()`. Then there are no writes and status is `.active`. When the game ends, `set(M1, 98304)` (the recorded original, not -1).
14. **Recovery: value already reset.** Given a record (same boot), M1 = 98304 (replugged or HID restarted). When `launch()`. Then there are no writes and the store is cleared.
15. **Corrupt record.** Given `load()` returns `.corrupt`. When `launch()`. Then there are no writes, the corrupt file is moved aside, and normal operation continues.
16. **Hotplug add mid-match.** Given holding M1. When M2 = 98304 is added. Then the record gains M2 (saved before the write) and `set(M2, -1)`.
17. **Hotplug remove mid-match.** Given holding M1 and M2. When M2 is removed. Then M2 leaves the record and there is no write to M2. At game end only M1 is restored.
18. **Replug mid-match.** Given holding M1. When M1 is removed and M1' (new id) is added at 98304. Then M1' is captured with original 98304 and set to -1.
19. **Slider moved mid-match, seen on a tick.** Given holding M1, system becomes 131072, M1 = 131072. When the timer fires. Then the original is adopted as 131072 (saved), `set(M1, -1)`. At game end `set(M1, 131072)`.
20. **Slider moved while the property was overwritten and never observed.** Given holding M1 (original == globalAtCapture == 98304), system now 131072, M1 still -1. When the game ends. Then `set(M1, 131072)` (follows the current system value).
21. **Per-device original kept.** Given M1 = 45056 (set by LinearMouse) and system 98304. When the session holds and then ends. Then `set(M1, 45056)`, not the system value.
22. **Someone restored before us.** Given holding, M1 externally set to 98304, game terminates before a tick. When `release()`. Then there are no writes and the entry is dropped.
23. **Write -1 fails.** Given `failWrites = {M1}`. When the game becomes frontmost. Then the record has no M1 (saved then removed), the status is `.writeFailed`, and the next tick retries.
24. **Restore fails, then succeeds.** Given holding, restore write fails. When the game ends. Then the status is `.restorePending`, the record is kept, and the timer keeps running. When the next tick succeeds, the store is cleared and the timer stops.
25. **Restore fails at quit.** Given restore fails. When `shutdown()`. Then the record stays on disk (for the next launch).
26. **Conflict detection.** Given holding M1. When another writer sets M1 = 45056 four times within 60 s (ManualClock) and the tick fires after each. Then there are 3 rewrites, the 4th is skipped, the status is `.conflict`, and the original is *not* the flapping value.
27. **Conflict window expires.** Given 3 rewrites at t=0..20 s. When a 4th external write lands at t=90 s. Then it is rewritten (the window slid) and there is no conflict.
28. **Conflict hint.** Given conflict and `runningBundleIDs` contains `com.lujjjh.LinearMouse`. Then the status names LinearMouse.
29. **Sleep.** Given holding. When `willSleep`. Then M1 is restored. When `didWake` with the game still frontmost, M1 is held again.
30. **HID unavailable after wake.** Given holding, `acceleration(M1)` returns nil. When the tick fires. Then there are no writes, the entry is kept, and no adoption happens. When it reads 98304 later, it is adopted and set to -1.
31. **Session resign.** Given holding. When `sessionResigned`. Then M1 is restored.
32. **Two game instances.** Given two GameClient processes. When one terminates and the monitor still reports frontmost or background. Then the controller follows `state`, not launch/terminate counts (a monitor-adapter test with a fake workspace).
33. **No polling when idle.** Given the feature is on and the game notRunning. Then `timer.isRunning == false`.
34. **Mixed devices.** Given M1 = 98304 and M2 = -1 (user's own raw). When holding. Then only M1 is written and recorded. When the session ends, only M1 is restored.
35. **Trackpad excluded.** A test of the device filter (pure function over service properties): a service with `HIDPointerAccelerationType = HIDTrackpadAcceleration` or a usage other than 1/2 is excluded; a service with the type missing but usage 1/2 is included.
36. **Restore-value function** (pure): all combinations of original vs globalAtCapture vs system (nil, -1, a value).

## 6. Sources

- heyitaki/cataclysm @ e406baf (MIT): `PointerAccel.swift` (originals and recovery keys L25-35, adopt L322-336,
  `restore` "only if still ours" L225-254, 5 s reassert + wake L192-203, write-ahead of held value L510-516),
  `Bridging.h` L7-36 (passive vs simple client), `Watcher.swift` L1-60,
  `packaging/io.github.heyitaki.cataclysm.watch.plist`, `CataclysmApp.swift` L898-925 (signals, atexit).
  https://github.com/heyitaki/cataclysm
- linearmouse/linearmouse @ 97c792b (MIT): `Modules/PointerKit/Sources/PointerKit/PointerDeviceManager.swift`
  L75-145 (mouse/pointer matching, device blocks, property callback), `PointerDevice.swift` L427-487
  (acceleration type and key, -1 handling), `PointerKitC/include/IOKitSPIMac.h` (SPI declarations),
  `LinearMouse/Device/Device.swift` L17-30 and L757-775 (restore per device from the system value),
  `LinearMouse/Device/DeviceManager.swift` L1017-1040 (system value from IOHIDSystem).
  https://github.com/linearmouse/linearmouse
- apple-oss-distributions/IOHIDFamily @ 777ccd9: `IOHIDEventSystemPlugIns/IOHIDPointerScrollFilter.cpp` L353-373,
  L779-890, L1004-1020; `HID/Headers/HIDEventSystemClient.h` L25-57.
  https://github.com/apple-oss-distributions/IOHIDFamily
- macOS SDK 27.0: `IOKit/hidsystem/IOHIDEventSystemClient.h`, `IOHIDServiceClient.h`, `IOHIDLib.h` L101-106.
