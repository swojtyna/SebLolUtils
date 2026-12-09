# Prior art: mxrlkn/mouselock

Status: read-only review, 2026-12-09. Source: `mxrlkn/mouselock` main `04dce36` (last commit 2022-11-11, 112 stars,
**MIT**), read via `gh api` (no clone, no build). Refs `mouselockApp.swift:<line>` = `src/mouselockApp.swift` on main.
Open PR #27 (HyrumLeal75, `ed1526d`, 2026-12-07) is the most relevant part and is reviewed separately below.

## 1. Upstream main (what ships)

Whole app = ~140 lines in two files (`src/mouselockApp.swift`, `src/ContentView.swift`).

| Topic | What it does | Ref |
|---|---|---|
| Listener | `NSEvent.addGlobalMonitorForEvents` for `mouseMoved`, `left/rightMouseDragged` (not `otherMouseDragged`). No CGEventTap. Runs on main thread, sees events after macOS has moved the cursor. | `mouselockApp.swift:50` |
| Warp strategy | Warps on **every** event: `target = clamp(pos + delta − lastCorrection)`, then `CGWarpMouseCursorPosition`. Re-adds deltas to make up for the ~250 ms local-event suppression after a warp. Events with `timestamp <= lastWarpTime` are dropped and the correction reset. | `:51-57`, `:65-88` |
| Associate | Never calls `CGAssociateMouseAndMouseCursorPosition` or touches `localEventsSuppressionInterval`. | – |
| Coordinates | `NSScreen.main` (screen with the key window, not the game's screen) for size and y-flip; force-unwrapped. | `:70`, `:98-103` |
| Area | Rectangle W×H **centered on NSScreen.main**, inset 1 pt. Not the game window: windowed off-center game breaks it (maintainer in #11). | `:72-81` |
| Area UI | Two free-text fields Width/Height, default `1920`/`1080`, stored in UserDefaults; non-numeric = full screen. No presets, no display picker, no auto-detect ("Can't detect resolution", #11). | `:22-27`, `ContentView.swift:8-18` |
| Activation | "Always" toggle, or per-app toggles; only one app hardcoded: `com.riotgames.LeagueofLegends.GameClient`. Checked per event via `NSWorkspace().frontmostApplication` (new NSWorkspace instance per mouse event). No hotkey (`CGKeyCodeInitializers.swift` is a leftover of removed "control keys", #8). | `:18-20`, `:60`, `ContentView.swift:19-30` |
| Permissions | None requested (global mouse monitor needs none). No UX for permissions. | – |
| App shell | Regular Dock app with a window, no menu bar item, no launch at login (asked in #9/#15/#21, never merged). Unsigned build → Gatekeeper block (#20). | `mouselockApp.swift:8-12` |

## 2. Known issues (all issues/PRs read, open + closed)

- **Jitter at high polling rate** (#17 open, #16): >250 Hz mice (G Pro, Superlight) jitter/teleport because of warp-on-every-event
  + delta bookkeeping; maintainer: "only got it to work by constantly updating the position", "very CPU heavy" (#14).
  #17 lists 7 tried approaches; edge-only warp "sticks to the border" (= the 250 ms suppression, not fixed upstream).
- **Trackpad drag erratic** (#14, wontfix).
- **Multi-monitor drift/escape** (#27): push-back at the edge, cursor escapes to neighbour display, click there steals focus;
  root causes = delta bookkeeping out of sync + `NSScreen.main`.
- **Side-button freeze** (#23 open PR), m3–m5 "sniper" effect (#25 open PR).
- **Crash** with Wine running when frontmost app has no bundle id (#3, force unwrap; fixed #4).
- **Quick pings in LoL** jumped the cursor (#1) → "control keys" hack, removed after Riot fixed it in patch 12.17 (#8).
- **Conflicts** with other cursor tools (CatchMouse, #11).
- No leak of *state* is possible: nothing session-wide is changed, so a crash just frees the cursor.
- LoL is the stated reason for the app (readme: "cursor not locked properly in borderless mode"). Fullscreen: #18
  user says it helps even in LoL fullscreen on multi-monitor 4K.
- Abandoned since 2022; forks: `kejedi/mouselock` (menu bar), `kjjd84/lolock` (= LoLock, LoL-only menu bar),
  `LoweloDev/mouselock-c`, `Apatay404/GameMouseLock` (claim high-polling fixes; not reviewed).

## 3. Open PR #27 "Clamp mode" (closest to our ADR-015)

Not merged. Refs are to the PR diff (`gh pr diff 27 -R mxrlkn/mouselock`).
- Reads the real position (`CGEvent(source: nil).location`), warps **only when outside**, no delta re-adding.
- Fix for edge sticking: `CGEventSource(stateID: .combinedSessionState).localEventsSuppressionInterval = 0` before
  each warp, plus `CGAssociateMouseAndMouseCursorPosition(1)` after (func `warp(to:)`).
- Area = largest on-screen window (≥ 640×480) of the frontmost PID from `CGWindowListCopyWindowInfo`, cached 1 s;
  fallback = last known bounds, then `CGDisplayBounds(main)`; **never follows the cursor's display**; cache cleared on
  `didChangeScreenParametersNotification`. W×H = centered sub-rect, `min(user, window)`, inset 1 pt.
- Adds `otherMouseDragged` (push-to-talk on side button).
- With Accessibility: active `.cgSessionEventTap` `.defaultTap` that **rewrites `event.location`** of moves and
  clicks (we must not do this, rule 2). Without permission: global monitor fallback, retry tap every 3 s.
- Author's measurement in monitor-only mode: cursor on another display for a single ~8 ms sample before being moved
  back. Matches our ADR-015 "one frame" known limit.
- Optional CSV debug log of every event in `~/Library/Logs/Mouselock/`, last 5 kept, with screen layout header.
- PR #24 (closed, unmerged) did a similar active `.cghidEventTap` rewrite; claims re-enable on `tapDisabledBy*`.

## 4. For SebLolUtils

Copy (ideas; MIT, so code copy is fine with notice, but it is small enough to rewrite):
1. `localEventsSuppressionInterval = 0` on a `.combinedSessionState` source **and** `CGAssociate…(1)` after warp
   (PR #27 `warp(to:)`). Our spec has only the associate trick; add the suppression setter as belt-and-braces.
2. Area anchored to the game window, falling back to last known bounds, never to the cursor's display (PR #27
   `currentLockBounds`). Matches ADR-016 default; invalidate on screen-parameter change (we reset to auto there).
3. Clamp user W×H to the window/display: `min(user, bounds)` (PR #27 `clampTarget`); trim whitespace in input.
4. Include `otherMouseDragged` in the tap mask (upstream misses it, `mouselockApp.swift:50`; #23/#25 side-button bugs).
5. Opt-in debug event log (CSV, rotated, screen layout header) → great for "cursor escaped" reports; off by default.
6. Gate on frontmost bundle id `com.riotgames.LeagueofLegends.GameClient` (`mouselockApp.swift:19`) — same id we use.

Avoid:
1. Warp on every event + delta compensation (`mouselockApp.swift:65-88`): root cause of #17 jitter, #27 drift, CPU load.
2. `NSScreen.main` / y-flip math (`:70`, `:98-103`): wrong on multi-monitor; use CG global coords + `CGDisplayBounds`.
3. Screen-centered area with a 1920×1080 default (`:22-27`): users had to type their resolution (#11); default to window.
4. Per-event `NSWorkspace()` allocation + frontmost lookup (`:60`); cache frontmost app from
   `didActivateApplicationNotification` and keep the tap callback trivial.
5. Force unwraps on frontmost app / screen (`:60` pre-#4, `:70`, `:100`): crashed with Wine (#3).
6. `CGWindowListCopyWindowInfo` inside the event callback (PR #27, every 1 s from tap/monitor): do it off the tap thread.
7. Rewriting event locations / redirecting clicks (PR #24, #27 tap path): violates our rule 2 and needs Accessibility.
8. Dock-window-only app, unsigned release (#9, #20, #21): we are menu bar + signed already.
