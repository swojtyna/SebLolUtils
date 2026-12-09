# Architecture

Inputs: `.ai/research/tech.md`, `raw-mouse.md`, `menu-ux.md`, `practices.md`, `spike-hid-write.md`.
Hard rules: `.ai/rules.md`. Change this file only together with an ADR entry at the end.

## Product (v0.1)
Menu bar app (no Dock icon). One feature: **Raw Mouse in Game** — while the LoL match client
(`com.riotgames.LeagueofLegends.GameClient`) is frontmost, every mouse-type pointer device gets
`HIDMouseAcceleration = -1` (no acceleration, what the game's "Use software mouse" did before patch 26.24); original
per-device values are restored when the match ends / loses focus / feature off / quit / signal / sleep / session switch,
and after a crash on the next launch. Plus: Launch at Login toggle, About, Quit. Every feature off by default.

## Layout (pure SwiftPM, no Xcode project)
```
Package.swift                 swift-tools 6.x, platforms: macOS 14
Sources/SebLolUtilsCore/      pure logic, no system frameworks except Foundation (lint rule no_process_in_core)
  RawMouse/                   RawMouseController, HeldDevice, RecoveryRecord, RawMouseStatus, restoreValue(), conflict detector
  Game/                       GameState, ActivationPolicy, gameState(from: RunningAppsSnapshot) pure derivation
  Menu/                       MenuModel = pure func of AppState -> [MenuItemModel] + IconState
  Ports/                      protocols: PointerDeviceService, GameMonitor, SystemEvents, RecoveryStore,
                              SettingsStore, LoginItemService, WallClock, RepeatingTimer, Logger port
Sources/SebLolUtilsSystem/    adapters (IOKit, AppKit, ServiceManagement); thin, no decisions
  IOHIDPointerDeviceService   public simple client for reads/writes (spike), owns the client for its lifetime;
                              device add/remove via IOServiceAddMatchingNotification (public) or passive-client SPI
                              behind one bridging file if needed
  WorkspaceGameMonitor        NSWorkspace launch/terminate/activate + runningApplications snapshot at start and wake
  WorkspaceSystemEvents       sleep/wake, session resign/activate, kern.bootsessionuuid, running bundle ids
  JSONFileRecoveryStore       ~/Library/Application Support/<bundle id>/raw-mouse-recovery.json, atomic writes
  UserDefaultsSettingsStore, SMAppServiceLoginItem, DispatchRepeatingTimer, SystemClock, OSLogger
Sources/SebLolUtils/          executable: @main SwiftUI App with MenuBarExtra(.menu), AppModel (@Observable,
                              @MainActor) = composition root; signal handling (SIGTERM/INT/HUP -> shutdown)
Tests/SebLolUtilsCoreTests/   Swift Testing only; fakes in Tests/SebLolUtilsCoreTests/Fakes/
Tests/SebLolUtilsSystemTests/ only pure pieces of adapters (device filter over property dicts, JSON store in temp dir)
scripts/check.sh              swiftlint --fix, swiftlint --strict, swift build, swift test --xunit-output + test-gate
scripts/test-gate.sh          LC_ALL=C; fail if any test > 0.04 s or report empty; Tests/slow_tests_debt.txt (shrink-only)
scripts/bundle.sh             build universal release, wrap .app (LSUIElement, bundle id), vtool SDK stamp fix, ad-hoc sign
.github/workflows/ci.yml      runner label xcode-27: check.sh + bundle + upload artifact; tag -> release zip
```
Bundle id: `io.github.swojtyna.SebLolUtils`. Min macOS 14 (`@Observable`, `SMAppService`).

## Core design
- **Level-triggered controller** (`RawMouseController`, `@MainActor`, synchronous): keeps inputs (enabled, game state,
  policy, sleeping, session active, terminating) and calls `reconcile()` on every event: `desired ? hold() : release()`.
  Exact rules: `.ai/research/raw-mouse.md` §2–3 (write-ahead persist before every HID write; never capture -1; restore
  only where value still reads -1; restoreValue follows current system value when device followed system; 2 s tick only
  while holding or restore pending; conflict = >3 rewrites/60 s per device → stop + status names suspected app).
- **Launch recovery** runs first, regardless of the toggle; different `bootSessionID` → clear without writes; corrupt
  file → moved aside, no guessing.
- **No watcher process** in v0.1 (avoid cataclysm's relaunch-from-Trash).
- **Menu is a pure function** of `AppState` (game state, feature statuses, login item, errors) → `MenuModel`; the SwiftUI
  view only renders it. Menu content per state: `.ai/research/menu-ux.md` (status line, one toggle with live subtitle,
  ⚠︎ actionable rows, Launch at Login, About, Quit; option-click: Restore Now, Copy Diagnostic Info). Icon: outline idle,
  filled while holding, badge on error. No "coming soon" rows.
- **DI:** init injection, one composition root (`AppModel`), protocols named by role, system types suffixed by
  mechanism (`IOHID…`, `Workspace…`, `JSONFile…`). No singletons, no global state.
- **Time:** injected `WallClock` + `RepeatingTimer`; tests use `ManualClock`/`ManualTimer.fire()`. No sleeps anywhere in tests.
- **Logging:** `os.Logger` behind a small port; no `print`.

## Testing
Swift Testing only. `makeSUT` returns only the object under test; fakes are created in the test and passed in.
Doubles: `Fake…` (working in-memory), `Spy…` (records calls). The 36 cases in `raw-mouse.md` §5 are the minimum for the
controller, plus menu-model and game-state tables. Each test ≤ 0.04 s, enforced by `scripts/test-gate.sh` in CI.

## Distribution
Ad-hoc signed universal zip on GitHub Releases; README explains "Open Anyway". Developer ID + notarization later (user
decision, USD 99/yr). macOS 26: user may have to allow the app under System Settings → Menu Bar.

## ADR log
- **ADR-001 (2026-12-09) Pure SwiftPM + bundle script.** Fastest tests (~0.8 s incremental), simplest CI; verified
  MenuBarExtra .app builds, signs, launches. Rejected: Xcode project / XcodeGen / Tuist (heavier, no benefit for 1 target).
- **ADR-002 (2026-12-09) Per-device HID write via public simple client.** Spike: works unentitled, visible to hidutil.
  Global value stays the user's truth for recovery. Rejected: IOHIDSetParameter (deprecated, global), hidutil shell-out
  (kept as fallback idea only).
- **ADR-003 (2026-12-09) Controller with ports instead of a pure reducer.** The rules are stateful per device with
  write-ahead ordering; a synchronous @MainActor controller over fakes is simpler to read and still tests in µs.
  Pure functions are extracted where natural (restoreValue, device filter, game-state derivation, menu model).
- **ADR-004 (2026-12-09) No watcher process in v0.1.** Damage after a hard crash is per-device and volatile; launch
  recovery + replug fixes it.
- **ADR-005 (2026-12-09) `Clock` port renamed `WallClock`.** It shadowed the standard library's `Clock` protocol and
  forced module-qualified names in tests.
- **ADR-006 (2026-12-09) Held entries survive flaky scans.** Dropped only on `.removed` or 3 consecutive missed
  non-empty scans; an empty scan is "unknown". A device this app wrote during this boot that reads -1 is re-adopted from
  its last entry, never "ignored". (R1 findings A, B.)
- **ADR-007 (2026-12-09) Failed writes back off.** Retry after 2, 4, 8 … max 60 s on `WallClock`, log once; the toggle
  shows the user's setting, the warning row shows the failure.
- **ADR-008 (2026-12-09) `TerminationGuard` port.** Sudden and automatic termination are disabled while devices are held.
- **ADR-009 (2026-12-09) Recovery record privacy.** No device names; file mode 0600; only the newest `.corrupt-*` kept.
- **ADR-010 (2026-12-09) Single game-monitor subscriber.** `AppController` (Core/App) receives `LeagueState` (match +
  lobby flag), calls `RawMouseController.gameChanged()`, then refreshes the menu. Workspace snapshot decisions are pure
  Core code (`RunningApp`, `WorkspaceChange`); the adapter only pumps events. `AppShell` port covers pasteboard, About,
  Login Items settings and terminate.
- **ADR-011 (2026-12-09) Conventions.** Doubles `Fake…`/`Spy…`; ports used on main are `@MainActor`; `NoopLogSink`
  instead of optional logger; lint allows only Foundation imports in Core. Restore Now lasts until the match ends.
  The status line uses an SF Symbol, never the game's icon.
- Known debt: `RawMouseController.swift` still ~440 lines after extracting ConflictTracker, LaunchRecovery,
  RecoveryRecordWriter, MissedScanCounter, WriteRetryBackoff; split further when the next feature lands.
- **ADR-012 (2026-12-09) Dev-only `MenuPreviews` target.** Renders README images from `MenuModel` with ImageRenderer
  (`scripts/render-previews.sh` → docs/images/). Native menu items can't render offscreen and this session has no
  Screen Recording permission, so README images are labeled as rendered previews; replace with real screenshots later.
- **ADR-013 (2026-12-09) Removal is evidence-based; restore covers dropped entries.** The adapter emits `.removed` only on
  an IOKit termination of that service, or after 3 non-empty misses when a termination can't be mapped; an empty
  enumeration is unknown. Release restores any device written this boot (`WriteLedger`) that reads -1 and has no held
  entry. Missed-scan drops stay in the record until restored. (R1 verification finding.)

## v0.2 decisions (user, 2026-12-09)
- **ADR-014 Multi-feature host.** `Feature` protocol + `FeatureHost` in Core per `.ai/research/multi-feature.md`;
  Raw Mouse wrapped by an adapter (controller untouched); one recovery file per feature with a scope (boot/persistent/
  process); v0.1 `raw-mouse-recovery.json` unchanged. Menu: "During a match" section, one checkbox per feature.
- **ADR-015 Cursor Lock = edge guard.** Listen-only event tap on its own thread; when the cursor leaves the lock area it
  is warped back to the edge; events are never modified or created; no cursor detach; active only while the match is
  frontmost. Geometry ported from heyitaki/cataclysm `JailMath.swift` (MIT notice kept). Known limit: a very fast flick
  can show the cursor outside for one frame. Strict tap-rewrite mode may come later as an opt-in. Spec:
  `.ai/research/cursor-lock.md`.
- **ADR-016 Lock area editable from the menu (like LoLock).** Default = detected game window bounds (never read game
  files); menu shows current area and offers presets + "Custom…" (small input dialog for width × height, display,
  centered/offset); stored in settings; clamped to display bounds; resets to auto when the display layout changes.
- **ADR-017 Input Monitoring permission.** Accepted. Handle denial properly: preflight (CGPreflightListenEventAccess),
  request only when the user enables the feature, warning row with a button that deep-links to System Settings →
  Privacy & Security → Input Monitoring, poll until granted; explain why in plain words. (Relaunch after a grant:
  ADR-028.)
- **ADR-018 Hot Corners off for the whole game run** (GameClient launched → exited), Dock restart once each way;
  originals persisted across reboot. Spec: `.ai/research/match-profile.md` A.
- **ADR-019 Private APIs accepted** for Shake to Locate (`SLSPackagesDisableFindCursor`) and System Shortcuts
  (`CGSSetSymbolicHotKeyEnabled`); resolved via dlsym; the option hides itself when the symbol is missing.
- **ADR-020 System Shortcuts = one checkbox + submenu of 4 groups** (Mission Control & app windows; Spaces/desktop
  switching incl. ⌃1–9; Spotlight & Launchpad; Notification Center), all on by default. ⌘Tab and screenshots never
  blocked. Restore puts back the user's saved state, not a blind enable.
- **ADR-021 Menu bar icons** from `Resources/MenuBar/*.png` (template images: idle outline, active filled, attention
  badge), SF Symbol fallback when not bundled.

## How to add a feature (since M6)
- Core: `Sources/SebLolUtilsCore/<Name>/` — a class conforming to `Feature` (descriptor incl. permissions, `launch(_:)`,
  `reconcile(_:)`, `perform(_:)`, `presentation(...)`, `diagnostics()`, `shutdown()`), its own ports, a `JournalRecord`
  with a `scope` (boot / persistent / process).
- System: `Sources/SebLolUtilsSystem/<Name>/` adapters; persistence via `JSONFileJournal<Rec>(directory:fileName:)`.
- App: `Sources/SebLolUtils/Features/<Name>Assembly.swift` with `static func make(_ shared: SharedAdapters) -> any Feature`
  (use `shared.systemEvents.child()`, `shared.termination.lease()`); register in `AppModel.makeController` features list.
- Tests: `Tests/SebLolUtilsCoreTests/<Name>/` with its own fakes. Permissions listed in the descriptor are requested,
  polled and shown by the host.
- **ADR-022 (2026-12-09, user) Cursor Restore = opt-in synthetic "A" — the only documented exception to rule 2.**
  LoL on macOS sometimes leaves the system arrow instead of its cursor; no safe non-input fix exists
  (`.ai/research/cursor-restore.md`). Separate checkbox, off by default, with a plain risk note (synthetic input,
  Vanguard unknown; next left click becomes attack-move; may type "a" in chat). Detection: public
  `NSCursor.currentSystem` polled ~4 Hz only while the match is frontmost; fire one "A" key press only after a detected
  switch to the arrow, max once per 5 s, never while a mouse button is held. Needs Accessibility (event posting).
- **ADR-023 (2026-12-09, user) Cursor Lock edge inset is a separate option, off by default.** Keeping the pointer
  1–2 pt off the top edge / edges next to another display prevents the cursor bug trigger, but kills edge camera pan
  (the user uses edge pan).
- **ADR-024 (2026-12-09, R2 P3) Hot Corners apply/restore never while the match is frontmost.** Apply when the League
  client (LeagueClientUx) or GameClient is running but GameClient is not frontmost (lobby/champ select), keep off for
  the whole League session, restore after both have exited. If the feature is toggled on (or retried) mid-match, defer
  until the match is not frontmost. Avoids Dock restarts kicking a fullscreen match out of its Space.
- **ADR-025 (2026-12-09, R2 F1) Cursor Restore safeguards tightened.** Polls count only while the pointer is over the
  game window and below a 40 pt menu-bar strip (outside = unknown); right before a press the live frontmost pid and the
  top window under the pointer must belong to GameClient (no Screen Recording needed); post-event access checked with
  CGPreflightPostEventAccess. The risk is shown once in a Turn On / Cancel alert on first enable (mentions key position:
  AZERTY or rebound attack-move send a different action). Cursor Lock, Cursor Restore and System Shortcuts use
  `FeatureContext.isDesiredWhileFrontmost` regardless of the hidden activation policy.
- **ADR-026 (2026-12-09, R2 F3b) Grouped menu + welcome window.** Features declare a `FeatureGroup`; menu sections
  Mouse / Stop macOS interrupting / Experimental; subtitles ≤ 45 chars (MenuTextLengthTests). First launch shows a
  one-screen welcome window (WelcomePolicy/WelcomeContent in Core, AppShell.showWelcome); launching a second copy posts
  a bundle-scoped distributed notification so the running copy shows the welcome window, then the second copy quits.
- **ADR-027 (2026-12-09) Live permission reads.** Superseded by ADR-028. `PermissionService.probe` returns every raw macOS answer
  (`PermissionProbe`); Core decides. Live check = `IOHIDCheckAccess` (PostEvent for Accessibility, ListenEvent for Input
  Monitoring); `AXIsProcessTrusted` and `CGPreflight…` are per-process caches, used only for "needs relaunch" (preflight
  false while the live check grants) or when there is no entry. Re-read on `com.apple.accessibility.api` and
  `com.apple.tcc.access.changed`, plus the 1 s poll. Still denied 10 s after Allow…/prompt: remove-and-add hint row
  (ad-hoc builds leave stale cdhash-bound entries). Diagnostics print the raw answers. See research/permissions.md.
- **ADR-028 (2026-12-09) Permissions: fresh-process reads, one automatic relaunch.** tccd's log on a real Mac shows
  `IOHIDCheckAccess` and `CGPreflight…` answer once per process, so ADR-027 never saw a grant made while running.
  The app reads each permission in-process once at launch (what its tap and poster can use) and live through a copy of
  its own executable (`--check-permissions`, Karabiner's pattern) on TCC change signals, menu open, wake and a 1 s poll
  while a feature waits. Live grant + launch denial = needs relaunch: the app quits through the normal path and
  relaunches itself (Karabiner, LinearMouse), marked `--relaunched-for-permissions`, never twice for the same
  permission (then a manual "Relaunch to finish" row). Accessibility is requested with the AX prompt; the prompt only
  without an entry, otherwise the Settings pane (AltTab). Remove-and-add hint row dropped. See research/permissions.md.
