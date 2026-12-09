# Research: "Cursor Lock in Game"

Status: research + design, 2026-12-09. No code written. Source read: heyitaki/cataclysm `e406baf` (MIT, © 2026 aki),
cloned for reading only. Prior analysis: lol-fun-test `research/01-cursor-lock/analysis.md` (Polish, 4 projects compared).
Refs below are `cataclysm/<file>:<line>`.

Feature: while `com.riotgames.LeagueofLegends.GameClient` is frontmost, the cursor cannot leave the game window
(2 monitors; windowed, borderless, or `FullscreenExclusive`). Own toggle, off by default. The lock area is the
detected window by default and can be overridden by the user (§3.7).

## 1. How cataclysm does it

| Topic | What it does | Ref |
|---|---|---|
| Tap | One **active** tap: `.cghidEventTap`, `.headInsertEventTap`, `.defaultTap` (can modify/drop). Mask: `mouseMoved`, 3× `…Dragged`, 3× down/up. Scroll gets a separate tail-append tap (disjoint masks on purpose). | `TapHost.swift:9-19`, `:59-68`, `:80-84`, `:184-193` |
| Tap thread | Main run loop, `.commonModes`; same thread as the 0.5 s AX refresh (AX timeout 50 ms per call). | `TapHost.swift:65`, `Jail.swift:8-17` |
| Disassociate | On engage: `CGAssociateMouseAndMouseCursorPosition(0)` **first**, then warp to the clamped position; on release `(1)`. Re-sent every refresh as self-heal (display change, wake, another process may re-associate). | `Jail.swift:173-191`, `:257-260` |
| Virtual position | Global `virtualPos`; per event `virtualPos = clamp(virtualPos + delta − pendingWarp)`. | `Jail.swift:29`, `TapHost.swift:36-39` |
| Warp feedback | A warp folds its displacement into the next event's delta, so `pendingWarp` is subtracted from **every** tapped type (clicks carry deltas too), then set to the applied step. Refresh re-clamp accumulates into it. | `Jail.swift:37-40`, `TapHost.swift:34-43`, `Jail.swift:249-256` |
| Delta rewrite | Writes `event.location = virtualPos` and `mouseEventDeltaX/Y = applied` so delta readers stop at the wall too. | `TapHost.swift:44-48` |
| Warp policy | `CGWarpMouseCursorPosition(virtualPos)` on **every** event: a stray re-association can't be detected, and at a corner a change-gated warp would never fire. | `TapHost.swift:49-52` |
| Clicks | Same callback, so down/up get the clamped location; nothing is swallowed. | `TapHost.swift:33-53` |
| Area | `Clamp`: rect inset 1 pt; windowed mode cuts the title bar (close-button rect via AX, else aspect-ratio table) and rounds corners (radius 18 pt, top arc shrunk by the title bar); borderless = plain rect. Corner projection rounds to whole points. | `JailMath.swift:22-59`, `:123-141`, `:158-176`; `Settings.swift:80` |
| Window rect | AX: focused (else main) window position/size, subrole, `AXFullScreen`, close button; failure → `.unreadable`, keeps last AX rect. Fallback until AX answers: `CGWindowListCopyWindowInfo(onScreenOnly, excludeDesktop)`, game PID, alpha > 0, largest ≥ 200 pt side; layer 0 = windowed, else borderless (League borderless = level 1000). | `Jail.swift:106-141`, `:146-167`, `:203-232`; `JailMath.swift:74-111` |
| Tracking | Polling 0.5 s + `didActivateApplication`; no AXObserver, no display callback. | `CataclysmApp.swift:323-339` |
| Multi-display | All in global top-left CG coords (window list, `CGDisplayBounds`, warp); NSScreen never used. Second display unreachable while locked. | `Jail.swift:163-166` |
| Fullscreen | Native fullscreen (AX flag) → release (game captures itself; a second capture "would fight its warps"). Exclusive fullscreen has no signal: display-sized bare window = borderless → plain rect (keeps cursor on the game's display). In the window-list fallback any display-sized window → release. | `JailMath.swift:61-72`, `:105-107`, `:113-121` |
| Title-bar drag | Press held outside the clamp defers engaging until mouse-up. | `JailMath.swift:143-156`, `Jail.swift:234-245`, `TapHost.swift:30-32` |
| Gate | Engaged only if feature on, tap exists (else cursor would freeze), frontmost bundle == game. | `Jail.swift:203-209` |
| Hotkey | ⌥⌘L via Carbon `RegisterEventHotKey` (no permission), toggles `jailEnabled`. | `Settings.swift:84-89`, `HotkeyCenter.swift`, `CataclysmApp.swift:184-194` |
| Tap disabled | Re-enable inside callback on `tapDisabledByTimeout/ByUserInput`; `revive()` every refresh (callback only runs if events still arrive); failed `tapCreate` retried each tick. | `TapHost.swift:21-25`, `:203-210`; `CataclysmApp.swift:342-350` |
| Crash safety | `CGAssociate(1)` at every launch (works without the grant); SIGINT/TERM/HUP via dispatch sources + `atexit`; **watcher process** (`--watch`, 1 s poll, SMAppService agent or LaunchAgent fallback) re-associates when the app disappears. A hung (not dead) app is not covered. | `CataclysmApp.swift:168-170`, `:898-925`, `:49-70`; `Watcher.swift` |
| Permission | Accessibility only (`AXIsProcessTrusted` polled 0.5 s; revoked → stop taps + re-associate). No Input Monitoring. | `CataclysmApp.swift:196`, `:212`, `:306-321`, `:1003` |
| PointerAccel | Independent feature: global acceleration via private IOHID SPI, reasserted 5 s, restored on the same exit paths. The jail integrates post-acceleration deltas, so it inherits whatever curve is active. | `PointerAccel.swift:1-37`, `CataclysmApp.swift:323-326` |

Attribution if we copy code (geometry from `JailMath.swift` is the likely candidate): keep the MIT notice
("Copyright (c) 2026 aki" + permission text) in `THIRD_PARTY_NOTICES.md` (also in the .app's Resources) and a header
comment in each derived file ("Derived from heyitaki/cataclysm JailMath.swift, MIT"). Do not copy Telemetry/worker.

## 2. Risk vs rule 2 ("never touch the game: no synthetic input")

Facts:
- An active tap that rewrites `location`/deltas does **not post** events (no `CGEventPost`), but every mouse event the
  game receives carries values our process computed. That is modified input; under the wording of rule 2 it counts as
  synthetic input. It also sits in the latency path of every mouse event (≤ 8000/s), and its own hang freezes input
  until macOS disables the tap.
- `CGAssociateMouseAndMouseCursorPosition(0)` is a session-wide cursor state the game itself also uses (games capture
  the cursor this way). Leaving it at 0 after a crash = frozen cursor; per cataclysm it does not reset when the process
  dies (`CataclysmApp.swift:168-169`, not verified by us). It needs a watcher process (contradicts ADR-004) and still
  fails on a hang.
- `CGWarpMouseCursorPosition` moves the cursor and **generates no event** (Apple doc). It is what any user-level cursor
  tool does; the game sees only the next real hardware event, unmodified, at the new location.

Vanguard on macOS: the game embeds `mvg.framework` (lol-fun-test topic 05). Riot has not published what the macOS
build flags. Riot's public policy: third-party programs "intended to offer a competitive advantage by affecting
gameplay" are bannable; no public case of a ban for a cursor-lock tool (LoLock, cataclysm) found. On Windows, Vanguard
is widely reported to treat injected input (SendInput, `LLMHF_INJECTED`) as suspicious; we found nothing equivalent
documented for modified CGEvents on macOS. **Unknown, not "safe".**
Sources: leagueoflegends.com/en-us/news/dev/dev-vanguard-x-lol/, riotgames.com/en/support/vanguard,
esports.gg/news/league-of-legends/vanguard-2-headed-to-mac-as-riot-cracks-down-on-cheaters.

| | (a) Edge guard: passive watch + warp at the edge | (b) Disassociate + passive delta integration + warp | (c) cataclysm: disassociate + active rewrite |
|---|---|---|---|
| Events the game gets | untouched | untouched (location = our last warp, one event stale; raw deltas keep pushing outward at the wall) | rewritten location + deltas |
| Rule 2 | complies | complies by letter; global capture state changed | **violates** (modified input) |
| Leak-proof | no: the cursor can show on the other display for ~1 event (≤ 1 frame); a click in that window lands outside → game loses focus | yes for clicks and image | yes |
| Crash / hang | harmless: cursor just becomes free | **frozen cursor**; needs watcher + hang watchdog | same as (b) |
| Fights the game's own capture (native fullscreen) | no: warps only when the cursor is actually outside | yes | yes (cataclysm releases in native fullscreen) |
| Permission | Input Monitoring for a listen-only tap (spike S1); none for `NSEvent` global monitor (slower, main thread) | same as (a) | Accessibility |
| Latency added to game input | none (listen-only) | none | callback per event |

**Recommendation: (a)**, done properly: listen-only `CGEventTap` on its own thread, area = game window (not the
screen, unlike LoLock), warp on exit with SDL's trick of `CGAssociateMouseAndMouseCursorPosition(1)` right after the
warp to cancel the 0.25 s local-event suppression (never leaves a 0). Port cataclysm's **geometry** (Clamp, title bar,
modes, window-list selection, deferred engage), not its tap. (c) stays out unless the user explicitly changes rule 2.

Tell the user (README + toggle subtitle on first enable):
1. It moves your cursor back when it leaves the game window; it never changes or creates mouse events the game reads.
2. A very fast flick can still show the cursor on the other screen for one frame; a click at that instant can leave
   the game (the lock re-engages when you return). That is the price of not modifying input.
3. Riot has not said what Vanguard checks on macOS; cursor-lock tools are QoL and none are known to be banned, but use
   is at your own risk.
4. macOS asks for Input Monitoring (if S1 confirms); the app works without it, just without Cursor Lock.

Spikes before coding (no game needed, all reversible):
- S1: does a mouse-only `.listenOnly` tap need Input Monitoring on macOS 26 (`CGPreflightListenEventAccess`)? If not,
  the permission row disappears.
- S2: warp-then-`CGAssociate(1)`: no suppression stutter; cursor on display 2 visible for ≤ 1 frame (240 fps video).
- S3: `CGWindowListCopyWindowInfo` gives the GameClient bounds and layer without Screen Recording in all 3 window modes.
- S4 (in match, user): edge-pan works with the 1 pt inset; native-fullscreen game never triggers a warp.

## 3. Design

### 3.1 Core (pure, `Sources/SebLolUtilsCore/CursorLock/`, Foundation only; CGRect/CGPoint come via Foundation)
- `LockGeometry` (derived from `JailMath.swift`, MIT header): `Clamp` (rect, top/bottom radius, `clamped(_:)`),
  `inferredTitleBarHeight(frame:)` (ratio table only, no AX), `lockClamp(mode:frame:cornerRadius:) -> Clamp?`.
- `GameWindowSelection`: `selectWindow(entries: [WindowEntry], gamePID:) -> WindowEntry?` (PID match, alpha > 0,
  sides ≥ 200 pt, largest area, front-most wins ties). `WindowEntry { pid, bounds, layer, alpha }`.
  `windowMode(entry:displays:)`: layer 0 → `.windowed`; otherwise `.borderless`; borderless with bounds == a display
  → `.displaySized` (exclusive or native fullscreen; we do **not** release: edge guard never fights the game).
- `edgeCorrection(location: CGPoint, clamp: Clamp) -> CGPoint?`: nil when inside, else the clamped point. This is the
  only function the tap thread calls.
- `LockArea` (§3.7) resolution: `resolveArea(setting:detectedWindow:displays:) -> AreaResolution`.
- `CursorLockController` (`@MainActor`, level-triggered like `RawMouseController`, ADR-003):
  inputs = `enabled`, `match: GameState`, `permission: PermissionState`, `window: WindowEntry?`, `displays: [Display]`,
  `areaSetting`, `leftButtonHeldOutside`, `sleeping`, `sessionActive`, `terminating`, `tapState`.
  `desired = enabled && match == .frontmost && permission == .granted && tap up && !sleeping && sessionActive &&
  !terminating && area != nil && !deferred`. `reconcile()` pushes `clamp` or `nil` to `EventTapService` and starts /
  stops the 0.5 s window poll (`RepeatingTimer`; only while enabled and frontmost).
  Status enum for the menu: `.off`, `.waitingForGame`, `.needsPermission`, `.noWindow`, `.deferred`, `.locked(Area)`,
  `.tapFailed`, `.customDisplayMissing`.
- Crash safety: (a) leaves no system state, so no recovery record. The controller never calls `CGAssociate(0)`.
  Defensive: on `release()` and termination the adapter drops the clamp and invalidates the tap; nothing to restore on
  next launch. (If (c) is ever adopted: persisted "disassociated" flag, `CGAssociate(1)` at launch only when the flag
  is set, signal/atexit restorers, watcher + hang watchdog, ADR replacing ADR-004.)

### 3.2 Ports (`Sources/SebLolUtilsCore/Ports/`)
- `EventTapService` (Sendable): `start() -> Bool`, `stop()`, `setClamp(_ clamp: Clamp?)`, `isRunning`,
  `onTapEvent: (TapEvent) -> Void` (`.disabledByTimeout`, `.leftUp`) delivered on main.
- `WindowBoundsProvider` (`@MainActor`): `windows() -> [WindowEntry]`, `displays() -> [Display]`
  (`Display { id: String /* CGDisplay UUID */, bounds, pointsPerPixel, name }`), `onDisplaysChanged`.
- `InputPermission` (named for role; covers Input Monitoring now, Accessibility if (c)): `state() -> PermissionState`
  (`.granted/.denied/.notDetermined`), `request()`, `openSettings()`.
- `CursorService`: `isLeftButtonDown() -> Bool`, `location() -> CGPoint`, `warp(to:)` (used for the one-off re-clamp
  when the area shrinks under a still cursor).
- Existing: `GameMonitor` (`LeagueState` gives frontmost + PID needed → add `gamePID` to `LeagueState`),
  `SystemEvents` (sleep/session), `SettingsStore` (+ `cursorLockArea`), `RepeatingTimer`, `LogSink`.

### 3.3 System adapters (`Sources/SebLolUtilsSystem/CursorLock/`, thin)
- `CGEventTapService`: dedicated `Thread` with its own `CFRunLoop`; `.cghidEventTap`, `.headInsertEventTap`,
  **`.listenOnly`**, mask = moved + dragged + down/up. Callback: re-enable on disabled types; read
  `Mutex<Clamp?>` (Synchronization); `edgeCorrection` → `CGWarpMouseCursorPosition` + `CGAssociateMouseAndMouseCursorPosition(1)`;
  always return the event unchanged. `revive()` on each controller tick. `stop()` = disable + `CFMachPortInvalidate` +
  stop run loop.
- `CGWindowListBoundsProvider`: `CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements])` mapped to
  `WindowEntry` (no names, so no Screen Recording); displays from `CGGetActiveDisplayList` + `CGDisplayBounds` +
  `CGDisplayCreateUUIDFromDisplayID`; changes via `CGDisplayRegisterReconfigurationCallback`.
- `TCCInputPermission`: `CGPreflightListenEventAccess` / `CGRequestListenEventAccess`; settings URL
  `x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent`; re-checked on menu open and every
  2 s while enabled-but-denied.
- `CGCursorService`: `CGEventSource.buttonState(.combinedSessionState, .left)`, `CGEvent(source:nil)?.location`, warp.
- Never: AX on the game, reading game files (`game.cfg` is off-limits), posting events, `CGAssociate(0)`.

### 3.4 Interplay with Raw Mouse
Independent controllers, both fed by `AppController` from the same `LeagueState` (ADR-010 fan-out). Edge guard reads
only locations, so acceleration −1 changes nothing for it; enabling order is irrelevant. Both active = raw deltas +
lock. Icon: filled if either feature holds. Diagnostics: add lock status + area.

### 3.5 Menu rows (pure `MenuModel`)
```
✓ Cursor Lock in Game        subtitle: "Locked to game window 1728 × 1117" | "Waiting for match" | "Off"
  Lock Area: Game window…    → opens Settings window (§3.7); subtitle "Custom 1920 × 1080, centered on DELL U2720Q"
⚠︎ Grant Input Monitoring…   (only when enabled and permission != granted) → request(), then openSettings()
⚠︎ Cursor Lock unavailable – Retry   (tapFailed)
⚠︎ Custom area's display not connected – using game window   (customDisplayMissing)
```
New `MenuAction`s: `toggleCursorLock`, `openCursorLockSettings`, `grantInputMonitoring`; `FeatureID.cursorLock`.

### 3.6 Window/game events
Activate/deactivate → `gameChanged`. Poll 0.5 s while enabled+frontmost + display reconfiguration + wake →
`windowChanged`/`displaysChanged`. Title-bar press outside (left down, cursor outside clamp) → `.deferred` until
`.leftUp` tap event (cataclysm `shouldDeferEngage`).

### 3.7 Lock area: detection and user override
- **Detected (default)**: game window bounds from `CGWindowList` (points, global coords) + window mode → `Clamp`.
  Display = the one containing the window's center. Shown as points and pixels (`bounds × backingScale`). The game's
  configured resolution is never read (`game.cfg` = rule 2); window bounds are what the game actually uses.
- **Setting** (`SettingsStore.cursorLockArea`, UserDefaults JSON, Codable):
  ```
  enum LockAreaSetting { case gameWindow
                         case custom(width: Double, height: Double, displayID: String?, anchor: Anchor) }
  enum Anchor { case centeredOnDisplay, centeredOnWindow, offset(x: Double, y: Double) /* from display top-left */ }
  ```
  `displayID` nil = the game's display. Display IDs are CGDisplay UUIDs (rule 4: nothing hard-coded).
- **Validation (pure `validateCustomArea`)**: width/height finite, ≥ 200 pt (same floor as window selection),
  ≤ display size (clamped, not rejected, flagged `.clampedToDisplay`); rect moved inside display bounds; non-finite
  or garbage JSON → `.gameWindow`. Corner radius 0 for custom areas.
- **Changes**: re-resolved on every display reconfiguration and window change. Stored display missing → fall back to
  detected window + status `.customDisplayMissing` (setting kept, not overwritten). Display smaller than stored size →
  clamp for this session, setting kept. Centered anchors recompute from the current display/window. Area shrink under
  a still cursor → one `CursorService.warp` to the clamped point.
- **UI: recommend a small Settings window**, not menu-only: numeric fields and a display picker don't fit
  `MenuBarExtra(.menu)` (no text input). SwiftUI `Window` opened from the "Lock Area…" row: Picker *Game window
  (detected 1728 × 1117 pt)* / *Custom*; width × height fields prefilled from detection; display picker
  (`localizedName`); position: centered on display / on game window / offset; "Use detected size" button; live
  validation message. Pure `LockAreaForm` view model in Core (parse, validate, preview text); the view only renders it.
  This adds a first window to the app → ADR entry (menu stays the main UI).

## 4. Unit tests (Given / When / Then, pure, each ≪ 0.04 s)

Geometry and selection
1. Given clamp (0,0,100,100), radius 0 / When location (50,50) / Then `edgeCorrection` = nil.
2. Given same / When (150,50) / Then (100,50) (right edge, inset already applied by `lockClamp`).
3. Given same / When (-20,-30) / Then (0,0) (corner, both axes).
4. Given radius 18 windowed clamp / When point in the top-left corner square outside the arc / Then projection onto the
   arc, rounded to whole points.
5. Given radius 18 / When point inside the corner square but inside the arc / Then nil.
6. Given windowed frame 1280×748 (16:9 content + 28 pt bar) / When `lockClamp(.windowed)` / Then rect starts 28 pt lower,
   inset 1 pt.
7. Given borderless frame / When `lockClamp(.borderless)` / Then plain rect inset 1 pt, radius 0.
8. Given frame 2×2 pt / When `lockClamp` / Then nil (no NaN area).
9. Given entries of other PIDs + a 100×100 game tooltip + a 1920×1080 game window / When `selectWindow` / Then the big one.
10. Given a game window with alpha 0 / When `selectWindow` / Then nil.
11. Given game window bounds == display 2 bounds, layer 1000 / When `windowMode` / Then `.displaySized`, clamp = display 2 rect.
12. Given two displays, display 2 left of display 1 (negative x) / When window on display 2 / Then clamp in global coords
    with negative origin, correction from x = 10 (display 1) back to display 2's max x.

Controller state machine
13. Given enabled, permission granted, window present / When match → `.frontmost` / Then tap gets the clamp, poll timer running.
14. Given locked / When match → `.background` (⌘⇥) / Then clamp nil, poll stopped.
15. Given disabled / When match frontmost / Then no clamp, no poll, status `.off`.
16. Given enabled, frontmost / When permission `.denied` / Then status `.needsPermission`, tap not started, menu shows grant row.
17. Given `.needsPermission` / When permission becomes granted / Then tap starts and clamp is set without relaunch.
18. Given frontmost, no game window yet (loading screen) / When window appears on next poll / Then locked.
19. Given locked / When window bounds change (mode switch) / Then new clamp pushed; cursor outside new area warped once.
20. Given left button held outside the clamp at activation / When reconcile / Then `.deferred`, no clamp; When `.leftUp` / Then locked.
21. Given locked / When system sleeps / Then clamp nil; When wake + still frontmost / Then clamp again.
22. Given `tapCreate` fails / When reconcile / Then status `.tapFailed`, no clamp; When tick and start succeeds / Then locked.
23. Given locked / When `.disabledByTimeout` event / Then revive called, still locked.
24. Given locked / When terminating / Then tap stopped, clamp nil, and no `CGAssociate(0)` was ever recorded by the spy.
25. Given Raw Mouse and Cursor Lock both enabled / When match frontmost / Then both hold; When Cursor Lock toggled off /
    Then Raw Mouse still holds.
26. Given locked / When `reconcile()` twice / Then exactly one `setClamp` call (idempotent).

Lock area override
27. Given setting `.gameWindow`, window 1728×1117 / When resolve / Then area = window clamp, source `.detected`.
28. Given custom 1920×1080 centered on display 1 (2560×1440 at origin 0,0) / When resolve / Then rect (320,180,1920,1080).
29. Given custom 3000×2000 on a 2560×1440 display / When resolve / Then clamped to 2560×1440, flag `.clampedToDisplay`, setting unchanged.
30. Given custom 150×900 / When validate / Then rejected "minimum 200 × 200 pt".
31. Given custom width NaN or corrupt JSON / When load / Then `.gameWindow`.
32. Given custom on display UUID "B" / When display B disconnects / Then area = detected window, status
    `.customDisplayMissing`, stored setting still names "B"; When B returns / Then custom area again.
33. Given custom offset (2000,0) 1000×800 on a 2560-wide display / When resolve / Then moved left to x = 1560 (inside).
34. Given custom centered on game window / When window moves to display 2 / Then rect recentered on the new window.
35. Given `LockAreaForm` with detected 1728×1117 / When "Use detected size" / Then fields 1728 and 1117, mode custom.
36. Given display with backing scale 2 / When form preview / Then text "1728 × 1117 pt (3456 × 2234 px)".
