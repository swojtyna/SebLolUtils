# Research: restoring the League cursor without synthetic input

Status: research only, 2026-12-09. No code run. Inputs: `prior-art-better-league.md`, dohooo/better-league `cd2b76b`
(shallow clone, read only), Reddit via Arctic Shift, Apple/SDL/WoW/Roblox reports. Bug: mid-match the large League
cursor turns into the small macOS arrow and stays that way until something changes the game's cursor state.

## 1. Root cause (best supported model)

LoL appears to call `[NSCursor set]` only when its own cursor *state* changes (hover enemy, targeting, ability).
If anything else puts the arrow on screen while the game's state stays the same, nothing puts the League sprite back.

Evidence that this is how it works:
- "When I activate an ability, the cursor switches to the in-game one for a minute" (r/lol `1gwbprz`). "Changes to the
  standard cursor until I hover something" (`14ogywr`). better-league's `A` press works the same way: it enters
  attack-move targeting, which is a state change (`CursorGuard.swift:7`, `:57-62`).
- In-game Video → Window mode Fullscreen → Borderless → Fullscreen fixes it **for the rest of that game**. Several people
  confirmed this, and you have to do it again every game (`1hajbri`, `1g59flq`).

What puts the arrow there (several of these are confirmed):
| Trigger | Evidence |
|---|---|
| **Pointer touches or clicks the top screen edge** in fullscreen, where the menu bar reveals. On notched MacBooks the zone is about 44 pt | r/lol `1hajbri`, `1g59flq` ("trigger is clicking on the upper edge"). SDL commit 560daa0: after the pointer goes near the top of a fullscreen window and comes back, "the cursor rects aren't respected", so the default cursor shows. Apple dev forums 803069: custom cursors revert when they touch the top edge in full-screen apps |
| **Pointer touches the edge next to a second display** | r/lol `14ogywr` (every window mode; in windowed, any edge) |
| **Background apps that set the cursor**, e.g. menu bar managers (Bartender; Ice and Thaw set `SetsCursorInBackground`) | WoW forum 2244877: "Bartender was causing the issue… since uninstalling it, I haven't had … the wrong cursor". `jordanbaird/Ice AppDelegate.swift:94` |
| System notifications, password prompts, Mission Control, Spaces swipe | Roblox devforum 3475698 (same class of bug in another game) |
| Hot Corners, Shake to Locate | Riot "Optimal settings for Mac players" (performance and interference, not cursor-specific) |
| macOS version | Several "started after Sequoia" reports (Dec 2024). Present on Tahoe too. Not tied to one version |

Not supported by evidence: cursor size accessibility setting, Game Mode, CGDisplayHide/Show balance.

Mechanism: when the pointer comes back from the menu-bar zone or another display, AppKit or WindowServer re-evaluates
the cursor for the game window. A window without cursor rects gets the arrow. League never re-sends its sprite.
This also means **any outside trick that just makes the game window re-evaluate its cursor yields the arrow again.**
The sprite comes back only when the game itself sets it.

## 2. Ways to restore it without sending input to the game

| Option | How | Touches game? | Works? | Risk |
|---|---|---|---|---|
| **A. Prevention: edge inset in Cursor Lock** (ADR-015) | While GameClient is frontmost, warp the pointer back so it stays 1–2 pt inside the top edge and inside edges next to another display | No (warps the system pointer only, as Cursor Lock already does) | Removes the two confirmed triggers. Untested in LoL | Top-edge camera pan may need the last pixel, so test it. No new private API |
| **B. Prevention: settings during a match** | Hot Corners off (ADR-018, already planned). Focus/Do Not Disturb on. Notification Center and Mission Control shortcuts off (ADR-020). Warn when a known background cursor setter is running (Bartender, Ice, Thaw) | No | Removes the secondary triggers | Low. Use a warning only, never quit other apps |
| **C. Recovery hint** | On detection, show a menu row or notification: "Video → Window mode → Borderless → Fullscreen fixes it for this game" (or "press A") | No | Confirmed by users (persists for the game) | None. Costs the user a few seconds |
| D. Repaint from our process | Capture the big sprite with public `NSCursor.currentSystem` (image + hotSpot), then `.set()` it with private `CGSSetConnectionProperty("SetsCursorInBackground")` | Reads the on-screen cursor image only | **Probably not.** dhansmair/erwin measured that a background `NSCursor.set()` "is undone at once, even after the private SetsCursorInBackground call". It only sticks over our own window that takes mouse events, which would steal the game's clicks | Private SPI. Low odds. A 30-minute spike at most |
| E. Cursor scale nudge (`CGSSetCursorScale`, AX pointer size up/down) | WindowServer re-renders the cursor | No | No: it re-renders the arrow that is already showing. No reports that it works | Visible flash; changes a user setting |
| F. `CGSHideCursor`/`ShowCursor`, invalidating cursor rects, overlay window | — | — | Cursor rects belong to the game process, and we cannot invalidate them from outside. Hide/show or an overlay brings back the arrow, the game's default | — |
| G. Activation toggle (activate another app, then the game) | The game gets resign/become active and may re-set its cursor (WoW: "Cmd+Tab out and back fixes it", not always) | Yes: the game loses focus mid-fight. Also a Space switch in fullscreen | Unconfirmed for LoL | High. macOS 14+ cooperative activation may also refuse it. Not recommended |

**Conclusion:** no proven non-input method *restores* the sprite. A + B *prevent* the known triggers, C tells the user
the proven one-time manual fix, and D is a cheap spike with poor odds.

## 3. If the user accepts a synthetic key (breaks rule 2: needs an explicit exception and an ADR)
- A no-op key (unbound F13–F19, or F6–F8) **will probably not help**. The redraw needs a cursor-state change, and an
  unbound key changes nothing. Not tested.
- `A` (better-league) is the only key known to work. Side effects: the next left click becomes an attack-move.
  With "attack move on key release" it can issue an attack-move right away. It types `a` into chat or shop search
  (better-league README, "Known limitations").
- Scope if accepted: only when the frontmost app is `com.riotgames.LeagueofLegends.GameClient` (not better-league's width
  heuristic), only on a detected big→small flip, never while a mouse button is held, at most once per 5 s with
  backoff (better-league: 1 retry after 450 ms, give up after 3 s, cooldown up to 30 s). Off by default, with a clear
  warning. Needs Accessibility. Vanguard risk is unknown.
- Safer middle ground: a **hotkey the user presses**? Pressing `A` yourself is already that. So C (a hint) gives most
  of the value with no exception.

## 4. Cheap detection
- Public: `NSCursor.currentSystem` (macOS 10.6+, check it is not deprecated) returns the on-screen cursor from any app.
  Classify by `image.size` in points (League ≥ ~40×48 vs arrow ~17×23; better-league threshold in
  `CursorReader.swift:51`). No private API and no Accessibility needed.
- Rate: poll only while GameClient is frontmost and a match runs, at **4 Hz** (enough for a hint; 240 Hz is only
  needed for instant key injection). Better: trigger a check when the pointer leaves the top band (≤ 50 pt) or
  crosses a display edge. Cursor Lock's listen-only tap already sees those moves. Keep a 1 Hz backstop.
- There is no public notification for cursor changes. `SLSCurrentCursorSeed` (private) is a cheaper change test, but
  the public call at 4 Hz is cheap enough. Fire a hint only after the cursor has been seen big this match (as
  better-league does) and has stayed small for ≥ 1 s.

## Sources
- r/leagueoflegends posts 1hajbri, 1g59flq (with comments), 14ogywr, 1gwbprz, 1hblzt5, 1eawbxn (Arctic Shift)
- SDL commit 560daa0 "Workaround a macOS cursor-related bug" (`SDL_cocoawindow.m`, `invalidateCursorRectsForView`)
- developer.apple.com/forums/thread/803069 (title/summary only; page blocked fetching)
- groups.google.com/a/chromium.org/g/blink-dev/c/HHpVKEBcYH8 (large custom cursors revert at edges, Chromium policy)
- us.forums.blizzard.com WoW threads 2244877 (Bartender, Cmd+Tab) and 1824002 (primary monitor, separate Spaces)
- devforum.roblox.com 3475698 (menu bar, Spaces, Mission Control, notifications)
- support.riotgames.com "Optimal settings for Mac players" (Hot Corners, Shake to Locate)
- github.com/dhansmair/erwin `MacGapCursor.swift:9-12` (background set undone); jordanbaird/Ice `AppDelegate.swift:94`;
  vinzdg/codenotch `BackgroundCursor.swift`
- dohooo/better-league README and `src/Core/CursorGuard.swift`, `CursorReader.swift`
