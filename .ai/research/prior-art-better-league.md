# Prior art: dohooo/better-league

Repo: https://github.com/dohooo/better-league (read at `cd2b76b`, 2026-09-16). Swift, ~870 lines, SwiftUI + AppKit,
macOS 26+ only (`resources/Info.plist` LSMinimumSystemVersion 26.0). 1 star, 9 commits in one week (2026-09-09..16),
inactive since. **No license** ("A license has not yet been specified", README) — do not copy code; ideas only.
Issues: none; one merged PR (#1, Wi-Fi switch).

## What "restores the League cursor" means
Not size, acceleration or software mouse. It fixes the known macOS bug where the large League cursor sprite turns
into the small system arrow mid-match. Mechanism (`src/Core/CursorGuard.swift`):
- 240 Hz `Timer` on main (`:38`). Reads the current global cursor image via **private SkyLight** symbols resolved with
  `dlopen`/`dlsym`: `SLSCurrentCursorSeed`, `SLSGetGlobalCursorDataSize`, `SLSGetGlobalCursorData` (CGS fallbacks)
  (`src/Core/CursorReader.swift:5-26`). Classifies by sprite rect: `width >= 40 || height >= 48` = "big" (League),
  else "small" (`CursorReader.swift:51`). Re-classifies only on seed change + 50 ms window (`CursorGuard.swift:94-103`).
- On big -> small flip it **posts a synthetic `A` key down/up** (`CGEvent ... post(tap: .cghidEventTap)`,
  `CursorGuard.swift:57-62`), relying on attack-move targeting to make the game redraw its cursor. Retries once after
  450 ms, gives up after 3 s, exponential cooldown up to 30 s (`:128-148`).
- Armed only when "full-screen" per a width heuristic: main display width >= widest screen + 100
  (`CursorGuard.swift:24`, `:83`). Not a frontmost check; README admits it can type `a` into chat/shop search.

**Our rule check:** it injects synthetic input into the game. Violates "never touch the game". No game files or
memory are read or written.

## Game detection
Bundle id `com.riotgames.LeagueofLegends.GameClient`, polled via `NSWorkspace.shared.runningApplications` every ~2 s
(`src/Core/LeagueGame.swift:4-9`, `CursorGuard.swift:68`, `WifiGuard.swift:27`). Running, not frontmost. Same id as ours.

## Second feature: Low-latency Wi-Fi (v0.2)
Lowers `awdl0` and `nan0` while the GameClient runs; re-lowers every 2 s because macOS raises awdl0 again
(`src/Core/WifiGuard.swift:44-66`). Root via a narrow sudoers rule installed once with `NSAppleScript ... with
administrator privileges`, validated with `visudo -cf` before `install -m 0440` (`src/Core/PeerToPeerRadio.swift:35-51`).
Runtime calls `sudo -n /sbin/ifconfig <if> up|down` (`:27-32`); authorization probe `sudo -n -l` (`:23-25`).
Interface state via `getifaddrs` (`:12-21`).

## Crash safety / restore
- Wi-Fi: list of interfaces it lowered is persisted to UserDefaults before/after each write (`WifiGuard.swift:12-16`);
  raised on match end, switch off, quit (`BetterLeagueApp.swift:139-142`), and on next launch **only if the switch is
  still on**. No signal handling, no sleep/wake handling.
- Cursor: nothing to restore (stateless injection).
- Single instance: `flock` on `~/Library/Application Support/Better League/guard.lock` (`GuardSession.swift:20-27`) plus
  bundle-id check that hands off to the running copy and exits (`BetterLeagueApp.swift:29-36`).
- Accessibility revocation: 2 s health timer disables the feature and shows a message (`src/App/GuardModel.swift:49-56`);
  grant flow prompts once then polls 1 s until trusted, then starts automatically (`:30-40`).

## Menu UX
Status item (SF Symbol `cursorarrow` / `cursorarrow.rays` for on, template image, `BetterLeagueApp.swift:95-101`) with
NSMenu: title, "Cursor Recovery" and "Low-Latency Wi-Fi" checkmarks, Show/Hide Window, Quit. Plus a borderless
Liquid Glass SwiftUI panel shown at launch (Esc / Cmd-W hides). File logs in `~/Library/Logs/better-league/` with 3 MiB
rotation (`src/Core/GuardLog.swift`). Also a CLI (`bin/lol`) sharing the engine.

## Worth adopting in SebLolUtils
1. **Watch for permission revocation while active**, not just until granted (`GuardModel.swift:49-56`). For Cursor Lock
   (ADR-017): while the tap is running, re-check `CGPreflightListenEventAccess`/AX every ~2 s; on loss stop the tap and
   show the warning row. Put the check in Core behind `TCCPermissionService` + `RepeatingTimer`, testable with fakes.
2. **AWDL during match as a future Match Profile / lag feature.** Their design is a good reference: narrow sudoers rule
   checked by `visudo -cf`, re-lower on every tick, persist "what I lowered" first. We would do it better: write-ahead
   record with boot-session scope (like `raw-mouse-recovery.json`), restore on launch regardless of the toggle, restore
   on sleep/signal, frontmost-or-running policy from `GameState`, and skip when on Ethernet (AWDLControl idea already in
   `menu-ux.md:13`). Consider SMAppService privileged helper instead of sudoers if we ever add more root actions.
3. **Single-instance guard** (`BetterLeagueApp.swift:29-36`): SebLolUtils has none found in `Sources/`. Two copies
   (Downloads + Applications) would both hold devices and fight over recovery files. Cheap to add: on launch, if another
   process with our bundle id runs, activate it and exit.
4. **"Cursor turned into the arrow" as a read-only diagnostic only** (optional, low priority): the seed + sprite-size
   check (`CursorReader.swift:36-51`) could feed Copy Diagnostic Info or a hint row ("press A to restore the cursor").
   Never inject the key. Cost: private SkyLight API, polling; probably not worth it unless users ask.

## What we already do better
- Frontmost-based activation via NSWorkspace notifications vs 2 s polling of running apps and a display-width
  heuristic (`CursorGuard.swift:83`).
- No synthetic input; no private APIs in shipped features (they use SkyLight SPI).
- Launch recovery independent of the toggle, signals, sleep/session handling, conflict detection; they restore Wi-Fi
  on next launch only if the switch is on and handle no signals.
- Testable Core with ports and the 0.04 s test gate; they have no tests (`scripts/verify.sh` only checks build/signing).
- macOS 14+ vs their 26+; licensed and documented.
