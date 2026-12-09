# Scaling to N features (v0.2 architecture proposal)

Date: 2026-12-09. Input for an ADR (ADR-014+) before v0.2 work starts. Scope: how the app grows from one feature
(Raw Mouse) to five (+ Cursor Lock, Disable Hot Corners, Disable Shake to Locate, Block System Shortcuts) without
`AppController` / `MenuModel` / `AppState` becoming god objects. The mechanisms of the four new features are researched
elsewhere; this file only fixes the seams they plug into.

Today's coupling points (what has to change): `AppEnvironment.rawMouse` (concrete), `AppState.isRawMouseEnabled` /
`rawMouseStatus` / `recoveryNotice`, `MenuAction.toggleRawMouse/.retry/.restoreNow`, `MenuModel.rawMouse*` text and
`makeIcon` switch, `DiagnosticReport` reading `PointerDeviceService`, and two single-subscriber ports owned by the
controller: `SystemEvents.onEvent` and `TerminationGuard`.

## 1. `Feature` abstraction (Core, `Sources/SebLolUtilsCore/Features/`)

```swift
public enum Permission: String, Sendable, CaseIterable { case accessibility, inputMonitoring }

public struct FeatureDescriptor: Sendable {           // static, one per feature
    let id: FeatureID                                  // settings key = "feature.\(id.rawValue).enabled" (unchanged)
    let title: String                                  // never changes with state (menu-ux §3)
    let offSubtitle: String                            // one line, ≤ 40 chars, shown only when no game
    let permissions: Set<Permission>                   // empty for Raw Mouse, Hot Corners, Shake to Locate
}

public struct FeatureContext: Equatable, Sendable {   // level-triggered input, built by FeatureHost (pure func)
    var league: LeagueState; var policy: ActivationPolicy
    var isEnabled: Bool          // the user's wish
    var hasPermissions: Bool     // all descriptor.permissions granted
    var isSleeping: Bool; var isSessionActive: Bool
    var isPaused: Bool           // "Pause All Until Match Ends"; host clears it when match == .notRunning
    var isTerminating: Bool
    var isDesired: Bool { isEnabled && hasPermissions && league.match.isActive(under: policy)
                          && !isSleeping && isSessionActive && !isPaused && !isTerminating }
}

public struct FeaturePresentation: Equatable, Sendable {  // what the menu needs, nothing feature-specific left in MenuModel
    var subtitle: String?
    var warnings: [MenuItemModel]   // ⚠︎ rows worded as the fix (+ ⌥ alternates), actions carry the FeatureID
    var notice: String?             // one-time info line (e.g. "Restored … after SebLolUtils quit unexpectedly")
    var activity: FeatureActivity   // .idle | .active | .attention  → icon + status-line count
}

@MainActor public protocol Feature: AnyObject {
    var descriptor: FeatureDescriptor { get }
    var onChange: (() -> Void)? { get set }
    func launch()                               // crash recovery from its journal; runs before any reconcile, regardless of the toggle
    func reconcile(_ context: FeatureContext)   // idempotent; second call with the same context writes nothing
    func perform(_ command: FeatureCommand)     // .retry | .restoreNow | .clearNotice
    func presentation(for context: FeatureContext) -> FeaturePresentation  // pure over the feature's status
    func diagnostics() -> [String]              // lines for Copy Diagnostic Info, no device names (ADR-009)
    func shutdown()                             // synchronous restore; a failed restore stays in the journal
}
```

Rules every feature follows (checked in review): one folder, own ports, own journal, no access to other features, no
AppKit in Core, status changes reported through `onChange`, permission absence handled by the host (feature just sees
`isDesired == false`), "Needs permission" never becomes "failed".

**Raw Mouse fit: adapter, not refactor (recommended).** Add `RawMouseFeature: Feature` (`RawMouse/RawMouseFeature.swift`,
~80 lines) that owns the existing `RawMouseController` and maps: `reconcile(ctx)` → `setPolicy`, `setEnabled`,
`restoreNow()` on the rising edge of `isPaused`, `gameChanged()`; `perform(.retry)` → `retry()`; `presentation` → the
`rawMouseSubtitle` / `rawMouseWarnings` / notice text moved verbatim out of `MenuModel` into
`RawMouse/RawMouseMenuText.swift`. The controller and its ~110 tests stay unchanged. Sleep/session and termination
reach it through the two fan-outs below, so the controller keeps owning its `SystemEvents` and `TerminationGuard`
ports exactly as now. Why: the controller's write-ahead rules are the riskiest code in the repo and have the densest
tests; changing its inputs buys nothing for v0.2. Folding the adapter into the controller (and the 440-line split noted
in the ADR log) is a later, separate commit once a second feature has proven the protocol.

## 2. Crash-safe journal: one file per feature (recommended)

- **Decision:** each feature owns `<Application Support>/<bundle id>/<feature-id>-recovery.json`. Raw Mouse keeps the
  exact name `raw-mouse-recovery.json` and `RecoveryRecord` v1, so **no migration**: v0.1 records are recovered by the
  same code as today (keep `JSONFileRecoveryStoreTests` plus a checked-in v0.1 fixture test).
- **Why not one file with sections:** every write becomes read-modify-write across features (a Hot Corners save could
  clobber a Raw Mouse write-ahead entry); one corrupt section blocks or forces aside the others; a shared schema file is
  a merge hotspot for parallel work; v0.1 would need a migration path that itself must be crash-safe.
- **Generic code instead of a generic file:** `JSONFileJournal<Record: JournalRecord>` (System, extracted from
  `JSONFileRecoveryStore`: atomic write, 0600, corrupt → `.corrupt-<ts>`, newest kept, unknown version = corrupt) and a
  `Journal<Record>` port + generic `LaunchRecovery<Record>` in Core. `JSONFileRecoveryStore` becomes
  `JSONFileJournal<RecoveryRecord>(fileName: "raw-mouse-recovery.json")`; the `RecoveryStore` protocol stays as a
  typealias-style conformance so the controller does not change.
- **Recovery scope per record type — important difference from v0.1:** `JournalRecord` declares
  `static var scope: RecoveryScope`:
  - `.boot` (Raw Mouse): volatile HID state; a record from another boot is cleared without writes (today's rule).
  - `.persistent` (Hot Corners `com.apple.dock wvous-*`, Shake to Locate, symbolic-hotkey based shortcut blocking):
    the change survives reboot, so a record from **any** boot must be restored. Same safety rule as raw mouse: restore
    only where the current value still equals what we wrote; otherwise the user changed it, drop the entry.
  - `.process` (event tap / cursor association): dies with the process, no journal at all; launch recovery is a no-op.
- Each record: `version`, `bootSessionID`, `updatedAt`, feature payload; write-ahead before every system write.
- Consequence to document in the README: after a crash with a `.persistent` feature active, settings come back on the
  next launch of SebLolUtils (Launch at Login makes that automatic). Recovery notices are per feature
  (`FeaturePresentation.notice`), so the menu can say what was restored.

## 3. Permissions as a shared concern

- Core: `Permission`, `PermissionStatus { granted, denied }`, port `PermissionService` (`status(_:)`,
  `request(_:)`, `openSettings(_:)`). System: `TCCPermissionService` (`AXIsProcessTrusted[WithOptions]` with prompt,
  `CGPreflightListenEventAccess` / `CGRequestListenEventAccess`, settings URLs).
- Core `PermissionMonitor` (inside `FeatureHost`): holds `granted: Set<Permission>`; polls with an injected
  `RepeatingTimer` every 1 s **only while** some enabled feature lacks a permission; also re-reads on menu open (same hook
  as login item) and on wake. A change → host rebuilds contexts → feature starts by itself. No relaunch.
- **Request on enable:** turning a feature on whose permission is missing calls `request(_:)` once per permission per
  launch (avoids a prompt storm), starts polling, keeps the setting on.
- **Menu:** one warning row per missing permission, listing the features that wait for it:
  `⚠︎ Allow Accessibility for Cursor Lock…` → `.grantPermission(.accessibility)` → `openSettings`. The toggle stays
  **checked and enabled** (shows the wish, like ADR-007), subtitle `Waiting for Accessibility permission`. This deviates
  from menu-ux §3E ("unchecked, disabled"): a disabled row can't be turned off, and ADR-007 already chose "toggle =
  setting, warning row = problem". Record in the ADR.
- **Revocation while active:** the poll (and event-tap disabled callbacks in the adapter) drops `hasPermissions`; the
  feature releases, the warning row returns.
- Risk to note: TCC grants are bound to the code signature; ad-hoc signed builds (user decision) lose Accessibility /
  Input Monitoring on every update. The warning row covers it; README must say so.

## 4. Menu for five features

Conventions kept from menu-ux.md: status line first; one-time notices; ⚠︎ rows worded as the fix between status and
features; titles never change; the subtitle carries state; footer fixed. Additions:
- A section header `During a match` (`MenuItemKind.sectionHeader`, `NSMenuItem.sectionHeader` on macOS 14) above the
  feature rows, so titles drop "in Game" (keys unchanged).
- Subtitles: no game → `offSubtitle` for off features, nothing for armed ones ("Waiting for a match" × 5 is noise;
  the checkmark says it). In lobby/match → only state-bearing text (`Active`, `Waiting for … permission`, `Failed …`,
  `Restore pending`); off features have no subtitle.
- Status line counts: `In match · 3 active`. Icon: `.error` if any feature is `.attention`, else `.holding` if any is
  `.active`, else `.idle` (the menu-ux §4 rule, aggregated).
- `Pause All Until Match Ends` (menu-ux §5) replaces the per-feature ⌥ "Restore Pointer Settings Now": shown while any
  feature is active; host sets `isPaused`. Warnings order: permissions, restore failures, apply failures, login item.
- Still no Settings window: all five are booleans. Add it when the first non-boolean option lands.

No game (Cursor Lock and Hot Corners on):
```
│ No game running                     (gray) │
│ ────────────────────────────────────────── │
│ DURING A MATCH                    (header) │
│   Raw Mouse                                │
│   Turns off mouse acceleration  (subtitle) │
│ ✓ Cursor Lock                              │
│ ✓ Disable Hot Corners                      │
│   Disable Shake to Locate                  │
│   Stops the cursor growing when shaken     │
│   Block System Shortcuts                   │
│   Mission Control, Spotlight and more      │
│ ────────────────────────────────────────── │
│   Launch at Login                          │
│   About SebLolUtils                        │
│   Quit SebLolUtils                    ⌘Q   │
```

In match, three features on:
```
│ [LoL] In match · 3 active           (gray) │
│ ────────────────────────────────────────── │
│ DURING A MATCH                             │
│ ✓ Raw Mouse                                │
│   Acceleration off · restores after match  │
│ ✓ Cursor Lock                              │
│   Cursor kept on the game display          │
│ ✓ Disable Hot Corners                      │
│   Hot corners off · restores after match   │
│   Disable Shake to Locate                  │
│   Block System Shortcuts                   │
│ ────────────────────────────────────────── │
│   Pause All Until Match Ends               │
│ ────────────────────────────────────────── │
│   Launch at Login · About · Quit  (footer) │
```

Permission missing (Cursor Lock on, Accessibility not granted):
```
│ [LoL] In match · 1 active           (gray) │   icon: outline + badge
│ ────────────────────────────────────────── │
│ ⚠︎ Allow Accessibility for Cursor Lock…    │ → opens Privacy & Security → Accessibility;
│ ────────────────────────────────────────── │   polled 1 s, starts by itself when granted
│ DURING A MATCH                             │
│ ✓ Raw Mouse                                │
│   Acceleration off · restores after match  │
│ ✓ Cursor Lock                              │
│   Waiting for Accessibility permission     │
│   …                                        │
```

One feature failed (Hot Corners write rejected):
```
│ [LoL] In match · 2 active           (gray) │   icon: outline + badge
│ ────────────────────────────────────────── │
│ ⚠︎ Couldn't turn off Hot Corners · Try Again│ → .retry(.hotCorners); ⌥ Copy Diagnostic Info
│ ────────────────────────────────────────── │
│ DURING A MATCH                             │
│ ✓ Raw Mouse                                │
│   Acceleration off · restores after match  │
│ ✓ Cursor Lock                              │
│   Cursor kept on the game display          │
│ ✓ Disable Hot Corners                      │
│   Failed – your settings are unchanged     │
│   …                                        │
```

## 5. Settings, composition root, tests

**Settings.** Keys are already per feature (`feature.<id>.enabled`, missing = off). New `FeatureID` cases
`cursorLock`, `hotCorners`, `shakeToLocate`, `systemShortcuts`; `rawMouse` keeps its raw value. No migration, no
schema key until the first incompatible change. `activationPolicy` stays global (decided: frontmost); per-feature
override is not needed (keyboard/cursor features must release on alt-tab anyway).

**Core types after the change.**
- `FeatureHost` (`Core/Features/FeatureHost.swift`): owns `[any Feature]`, `PermissionMonitor`, pause flag,
  sleep/session flags; builds `FeatureContext` per feature (pure `FeatureContext.make(...)`); launch order = every
  feature's `launch()` first, then subscribe, then reconcile; `shutdown()` calls every feature even if an earlier one
  fails to restore; game/system/permission change → reconcile all → `onChange`.
- `AppController` shrinks to menu actions, login item, shell, diagnostics; delegates feature work to `FeatureHost`.
- `AppState`: `league`, `features: [FeatureRowState]` (descriptor, isEnabled, presentation), `missingPermissions:
  [Permission: [String]]` (feature titles waiting), `isPaused`, login item fields. Feature-agnostic.
- `MenuAction`: `.toggle(FeatureID)`, `.feature(FeatureID, FeatureCommand)`, `.grantPermission(Permission)`,
  `.pauseAll`, plus the existing app actions (drops `CaseIterable`; nothing iterates it).
- `MenuModel`: generic loop over `state.features`; no feature names in it.
- Single-subscriber ports get fan-outs in Core: `SystemEventsFanout` (one real `SystemEvents`, hands each consumer a
  child conforming to `SystemEvents`) and `TerminationLeases` (each feature gets a `TerminationGuard` lease; the real
  guard allows sudden termination only when every lease allows it). Raw Mouse gets a child/lease → no controller change.
- `DiagnosticReport`: app info + state + `feature.diagnostics()` per feature (moves the device dump into Raw Mouse).

**Composition root (`Sources/SebLolUtils/`).** `AppModel.makeController()` builds shared adapters once (game monitor,
system events fan-out, termination leases, clock, permission service, journal directory) and a list
`let features: [any Feature] = [RawMouseAssembly.make(shared), CursorLockAssembly.make(shared), …]`. One file per
feature `Sources/SebLolUtils/Features/<Name>Assembly.swift` builds its System adapters and journal; `Shared` is a small
struct of the common adapters. Adding a feature = one new file + one line in the list.

**Tests (each ≤ 0.04 s, Swift Testing).**
- Host/app/menu use `FakeFeature` (`Tests/SebLolUtilsCoreTests/Fakes/FakeFeature.swift`): records `launch`/
  `reconcile(ctx)`/`perform`/`shutdown` calls, returns a scripted `FeaturePresentation`. Cases: launch order (all
  recoveries before first reconcile), shutdown reaches all features, permission gating table, poll starts/stops,
  request once per launch, pause cleared at match end, icon/status-count aggregation, menu ordering of warnings.
- Pure tables: `FeatureContext.make`/`isDesired`, `TerminationLeases`, `SystemEventsFanout`, each feature's menu text.
- Each feature: its own port fakes (`FakeDockPreferences` dictionary, `SpyCursorConfinement`, `FakeEventTap`,
  `FakeJournal<Record>`), recovery tests per scope (boot/persistent/process), "restore only if still our value".
- System tests: `JSONFileJournal` in a temp dir, v0.1 `raw-mouse-recovery.json` fixture decodes and recovers; pure
  parsers of preference dictionaries. No real taps, no CFPreferences writes, no TCC calls in tests.
- Raw Mouse controller tests untouched; `MenuModelTests` keep their raw-mouse expectations until step 8 changes text.

## 6. Ordered refactor plan (one commit each, `scripts/check.sh` green)

Serial (one agent, main):
1. `TerminationLeases` + tests; Raw Mouse wired through a lease. No behavior change.
2. `SystemEventsFanout` + tests; Raw Mouse gets a child. No behavior change.
3. `Features/`: `Permission`, `FeatureDescriptor`, `FeatureContext`, `FeaturePresentation`, `FeatureActivity`,
   `FeatureCommand`, `Feature` protocol, `FakeFeature`; add all four new `FeatureID` cases now (avoids later conflicts;
   settings tests already iterate `allCases`).
4. Move raw-mouse text out of `MenuModel` into `RawMouse/RawMouseMenuText.swift` (pure, tests moved). Menu output identical.
5. `RawMouseFeature` adapter + tests with existing `RawMouseFakes`.
6. `FeatureHost`; `AppController`/`AppEnvironment`/`AppState`/`MenuAction`/`MenuModel` go generic; `DiagnosticReport`
   uses `diagnostics()`; renderer (`MenuItemView`, `MenuPreviews`) follows the new actions. Menu output for Raw Mouse
   unchanged. Largest step; may be split into 6a host + 6b state/menu.
7. Generic `Journal<Record>` + `RecoveryScope` + `LaunchRecovery<Record>`; `JSONFileJournal`; raw mouse store becomes
   an instance; v0.1 fixture test.
8. Permissions: port, `PermissionMonitor` in host, `TCCPermissionService`, `.grantPermission`, warning row.
9. Menu v0.2 layout: `sectionHeader` kind, status count, `Pause All Until Match Ends`, shortened subtitles, icon
   aggregation; `Features/<Name>Assembly.swift` split in the app target; ADR-014 (feature protocol, per-feature
   journal + scopes, permission toggle semantics, menu layout).

Parallel afterwards (one worktree per feature). Each feature owns only:
`Sources/SebLolUtilsCore/<Feature>/`, `Sources/SebLolUtilsSystem/<Feature>/`, `Tests/SebLolUtilsCoreTests/<Feature>/`,
`Tests/SebLolUtilsSystemTests/<Feature>/` (if any), `Sources/SebLolUtils/Features/<Feature>Assembly.swift`, plus one
append-only line in the features list in `AppModel.swift` (trivial merge). Folders: `CursorLock`, `HotCorners`,
`ShakeToLocate`, `SystemShortcuts`. Nobody edits `Features/`, `Menu/`, `App/` or `Permissions/`; a needed change there
goes back to the serial owner as its own commit. If Cursor Lock and Block System Shortcuts both need an event tap,
each keeps its own tap adapter (macOS allows several); a shared one is extracted later, not up front.

Open for the safety reviewer (rule 2): cursor warping and dropping key events in a tap act on input the game receives;
confirm with the mechanism research that it stays a user-level macOS setting and is not "synthetic input".
