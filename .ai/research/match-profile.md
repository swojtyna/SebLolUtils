# Match profile: Hot Corners, Shake to Locate, system shortcuts (research, 2026-12-09)

Scope: three toggles, each off by default, active while the match client
(`com.riotgames.LeagueofLegends.GameClient`) is active, restored afterwards and after a crash (rules 2, 3).
Read-only investigation on macOS 26.7 (25G229); nothing on this Mac was changed. Items marked **SPIKE** are
unverified and need a manual test before code is written.

## 0. Findings in one table

| | A. Hot Corners | B. Shake to locate | C. System shortcuts |
|---|---|---|---|
| Mechanism | `com.apple.dock wvous-{tl,tr,bl,br}-corner` via CFPreferences + restart Dock | `SLSPackagesDisableFindCursor(cid, Bool)` (SkyLight, private), plus `CGDisableCursorLocationMagnification` journal | `CGSSetSymbolicHotKeyEnabled(id, Bool)` (SkyLight, private) |
| Immediate? | Only after Dock restart (`killall Dock`) | Yes per Deadeye (SPIKE) | Yes (AltTab ships it) |
| Persists | In prefs, across reboots | Pref: across reboots (SPIKE: does the call write the pref?) | Runtime only, WindowServer login session; survives our process exit/crash, cleared at logout (SPIKE: verify logout reset) |
| Permissions | none (unsandboxed) | none | none |
| Private API | no | yes, dlsym, may disappear | yes, dlsym, used since 10.x and present on 26.7 |
| Side effect | Dock flicker; Dock owns Spaces/fullscreen, so restarting it during a fullscreen match is a risk (SPIKE) | none known | none; Settings UI still shows shortcuts as enabled |
| v0.2 | yes, with apply at launch / restore at exit | yes behind a capability check, else hide toggle | yes |

## 1. Current values on this Mac (shape of data)

```
com.apple.dock: wvous-br-corner = 1, wvous-br-modifier = 0; tl/tr/bl keys absent (absent = no action)
NSGlobalDomain: CGDisableCursorLocationMagnification = 0   (shake enabled; key may also be absent)
com.apple.symbolichotkeys AppleSymbolicHotKeys: dict "<id>" -> {enabled: Bool, value: {type: "standard",
  parameters: [ascii|65535, virtualKeyCode, modifierMask]}}; missing id = Apple default (enabled)
  e.g. 79 (Space left)  {enabled 1, [65535, 123, 262144]}   ⌃←
       81 (Space right) {enabled 1, [65535, 124, 262144]}   ⌃→
       32/33 Mission Control / App windows, 36 Show Desktop, 64 Spotlight ⌘Space, 160 Launchpad key,
       118 Desktop 1 ⌃1 (disabled here), 28-31 screenshots, 163 Notification Center (disabled, no key)
```
Corner action codes: 0/1 none, 2 Mission Control, 3 App windows, 4 Desktop, 5 screen saver, 6 disable screen
saver, 10 display sleep, 11 Launchpad, 12 Notification Center, 13 lock, 14 Quick Note. Modifier: 0 none, 131072 ⇧,
262144 ⌃, 524288 ⌥, 1048576 ⌘.

SkyLight exports on 26.7 (`dyld_info -exports`): `SLSSetSymbolicHotKeyEnabled`, `SLSIsSymbolicHotKeyEnabled`,
`SLSSetSymbolicHotKeyEnabledForConnection`, `SLSGetSymbolicHotKeyValue`, `SLSPackagesDisableFindCursor`,
`SLSPackagesFindCursorIsDisabled`, `SLSPackagesSetFindCursorPrefs`. CoreGraphics re-exports the `CGS…` names.
`activateSettings` exists at `/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/`.

## 2. A. Hot Corners

**Mechanism.** Write `wvous-<c>-corner = 0` for every corner with an action (≠ 0/1) via
`CFPreferencesSetAppValue(..., "com.apple.dock")` + `CFPreferencesAppSynchronize`, then terminate Dock
(`NSRunningApplication(bundleIdentifier: "com.apple.dock").terminate()` or `killall Dock`; launchd relaunches it).
Restore writes the original value back (or deletes the key if it was absent) and restarts Dock again. Modifiers are
left alone. Gamely and Deadeye do exactly this (Deadeye: `Dock.write("wvous-\(name)-corner", int: "0")`, JSON state
file, restore deletes keys that were absent). No documented way to reload Dock prefs without a restart (Jamf thread,
unanswered); an AppleScript `System Events` → `expose preferences` route needs Automation permission and is unverified
on 14+ (rejected).

**Risks.** Dock restart = flicker, and Dock owns Spaces and fullscreen Spaces. Restarting it while LoL is a native
fullscreen Space may drop focus or shuffle Spaces (**SPIKE 1**). Therefore default activation policy for A is
`whileRunning` (apply when GameClient launches, before it goes fullscreen; restore when it exits), not
`whileFrontmost` (would restart Dock on every ⌘Tab). Restarting Dock also resets its other transient state
(e.g. open Launchpad); acceptable. Managed (MDM) corner prefs: write fails or is overridden; detect
`CFPreferencesAppValueIsForced` and show "managed by your organisation".

**Game safety.** Pure user preference change, the same as System Settings. Game untouched.

**Restore semantics.**
- Journal before write: `{corner: original value or absent}` only for corners we change.
- Restore a corner only if it still reads 0 (what we wrote). If the user set a new action mid-match, the user wins:
  drop that entry, do not overwrite, do not re-zero it this match.
- Record survives reboots (prefs persist): **do not** discard on a different `bootSessionID` (unlike Raw Mouse).
- One Dock restart per apply and per restore (batch all corners); none if nothing changed.

## 3. B. Shake mouse pointer to locate

**Mechanism.** `defaults write -g CGDisableCursorLocationMagnification -bool true` takes effect only after logout
(Jamf, MacRumors; confirmed in prior notes). WindowServer state can be flipped at runtime with the private
`SLSPackagesDisableFindCursor(SLSMainConnectionID(), disabled) -> CGError`, as Deadeye (GPL-3.0, 2026-08) does via
dlsym; Deadeye restores by calling it again with the journaled value and deletes the global key if it was absent,
which suggests the call also writes the pref (**SPIKE 2**: after calling, does `defaults read -g
CGDisableCursorLocationMagnification` change? does shake stop immediately? does it survive logout?).
`SLSPackagesFindCursorIsDisabled` gives a read-back for verification (signature to confirm in SPIKE 2).
Counter-example: GameKeysForMac writes the key into its own app domain (`UserDefaults.standard`), which has no
system effect. The shared cache contains the key string once and no notification name, so no public route exists.

**Risks.** Private symbol, unknown signature stability; resolve with dlsym at launch and hide the toggle (with a
"Open Accessibility settings" row instead) when missing. No permission needed. Game untouched.

**Restore semantics.** Journal `{prefValue: true|false|absent, runtimeWasDisabled: Bool}` before the call. Restore:
call with the original runtime state; if SPIKE 2 shows the call writes the pref, put the pref back to the journaled
value (delete if absent). If the user turned shake off/on in Settings mid-match (read-back differs from what we
set), the user wins. Record survives reboot only if the pref is persisted by the call; otherwise discard on a
different boot.

## 4. C. System shortcuts

**Options compared.**
1. `CGSSetSymbolicHotKeyEnabled(id, false)` (**recommended**). Immediate, no permission, no plist writes, no Settings
   UI change. AltTab ships it to disable ⌘Tab (comment: "the effect of enabling/disabling persists after the app is
   quit"; re-enables in its `emergencyExit`). LinearMouse KeyKit wraps the same API with an ID table. Symbolic
   hotkeys are matched in WindowServer before apps see the key, so disabling the hotkey is the clean way and the key
   then simply reaches the game as an ordinary keystroke (e.g. ⌃1 emote instead of "Desktop 1").
2. Edit `com.apple.symbolichotkeys` + `activateSettings -u`. Persistent plist change (crash leaves the user's
   shortcuts off until restore), and `activateSettings -u` re-applies all user input settings (keyboard, mouse,
   trackpad), which can undo Raw Mouse's per-device `HIDMouseAcceleration` (**rejected**).
3. CGEventTap swallowing keyDown (GameKeysForMac). Needs Accessibility; our process sees every key typed into the
   game and alters the game's input stream (keylogger-shaped next to Vanguard, grey zone for rule 2); taps get
   disabled on timeout; whether a session tap sees ⌃↑ before WindowServer's hotkey layer is unclear (**rejected**).
   It is the only route for non-symbolic keys such as ⌘Q/⌘H, which we deliberately leave alone.

**Default set (explicit, shown in the menu subtitle):**

| id | Shortcut (default) | Why |
|---|---|---|
| 32, 34 | Mission Control (⌃↑ / F3) | leaves the game Space |
| 33, 35 | App windows (⌃↓) | same |
| 36, 37 | Show Desktop (F11) | hides the game |
| 79-82 | Move to Space left/right (⌃← ⌃→) | leaves the fullscreen Space |
| 118-126 | Switch to Desktop 1-9 (⌃1…) | clashes with LoL ⌃1-⌃4 emotes |
| 160 | Launchpad (F4) | covers the game |
| 64 | Spotlight (⌘Space) | steals focus |
| 163 | Notification Center | steals focus |

Not blocked by default: ⌘Tab (1, 2; deliberate exit, AltTab conflict), screenshots 28-31/184 (useful, don't leave
the game), input-source switching 60/61, Force Quit. Siri and Globe/fn actions are not symbolic hotkeys (Siri pref
domain) and trackpad swipes are gestures: out of scope for v0.2, listed in the menu help.

**Rules.** Disable only ids currently enabled (`CGSIsSymbolicHotKeyEnabled`); journal those ids before calling.
Restore target per id = the user's persisted setting (plist `enabled`, missing = enabled), not blind `true`, so a
shortcut the user turned off in Settings mid-match stays off. Runtime state ends with the login session, so a record
from another boot or login session is cleared without calls. If something re-enables an id mid-match (Settings, another
app), re-apply at most 3 times per 60 s, then stop and warn (same conflict rule as Raw Mouse).
**SPIKE 3:** does `SLSSetSymbolicHotKeyEnabledForConnection` auto-revert when our connection dies? If so, crash
safety becomes free; adopt it.

**Game safety.** Changes WindowServer hotkey state only, as System Settings does; no event tap, no synthetic
input, game memory/files untouched. The game receives keys it would otherwise never see (⌃1 etc.); that is normal
input from the user.

## 5. Shared pattern: `SystemSettingFeature`

```
Core (pure, Foundation only)
  protocol SettingPort<Value>       read() -> Value?, write(Value?) throws, apply() throws  // apply = Dock restart / no-op
  struct SettingJournal<Key,Value>  entries [Key: Original<Value>], scope: .persistent | .bootSession(id)
  enum   Original<Value>            .absent | .value(Value)
  func   plan(desired: Bool, current: [Key: Value?], journal, target) -> [Action]   // pure
         Action = .capture(key, original) | .write(key, value) | .restore(key, value?) | .dropUserChanged(key) | .apply
  final class SystemSettingController<Key,Value> (@MainActor, level-triggered like RawMouseController):
         inputs: enabled, LeagueState + ActivationPolicy, sleeping, terminating; reconcile() runs plan, persists the
         journal before every write (write-ahead), executes actions, logs
  LaunchRecovery generalised: per-feature record; scope decides whether a boot change clears it
Ports implemented in System
  HotCornerPort (CFPreferences com.apple.dock + DockRestarter port), FindCursorPort (dlsym SkyLight),
  SymbolicHotKeyPort (dlsym CGSSet/IsSymbolicHotKeyEnabled + CFPreferences read of com.apple.symbolichotkeys),
  JSONFileJournalStore (one file per feature, 0600, atomic, corrupt moved aside)
```
A: Key = Corner, Value = Int, scope persistent, apply = restart Dock, policy whileRunning.
B: Key = Unit, Value = Bool, scope from SPIKE 2, apply = no-op, policy whileFrontmost.
C: Key = HotKeyID, Value = Bool (enabled), scope bootSession(boot + login), apply = no-op, policy whileFrontmost.
Capability check (symbol present) feeds the menu model: missing symbol → toggle hidden + explanation row.
FeatureID gains `hotCorners`, `findCursor`, `systemShortcuts`; one ADR for the generic controller.

## 6. Test cases (Given / When / Then), all on fakes, ≤ 0.04 s

### A. Hot Corners
1. Given br=1 others absent, When match starts, Then no write and no Dock restart.
2. Given br=2 (Mission Control), When match starts, Then journal {br: 2} saved before write br=0, then 1 Dock restart.
3. Given tl=5, br=12, When match starts, Then both zeroed and exactly 1 Dock restart.
4. Given held {br: 2}, When match ends, Then br=2 written, journal cleared, 1 Dock restart.
5. Given tl absent before the match (no action, never written), When restore, Then tl stays absent and is not journaled.
6. Given held {br: 2} and user sets br=4 mid-match, When match ends, Then br stays 4, no Dock restart for br.
7. Given held, When app crashes and relaunches on a different boot, Then br restored to 2 (persistent scope).
8. Given held and journal save fails, When match starts, Then no corner is written, warning shown.
9. Given policy whileRunning, When user ⌘Tabs out and back, Then no write and no Dock restart.
10. Given feature turned off mid-match, Then restore runs immediately.
11. Given corrupt journal on launch, Then file moved aside, no writes.
12. Given corner pref forced by MDM, When match starts, Then no write, status "managed".

### B. Shake to locate
1. Given symbol missing, Then toggle hidden and help row shown; no calls.
2. Given shake enabled (pref 0), When match frontmost, Then journal {pref: false, runtime: enabled} saved, then disable call.
3. Given pref already true (user disabled shake), When match starts, Then no call, empty journal.
4. Given held, When game loses focus, Then enable call made, journal cleared.
5. Given pref was absent, When restore, Then pref deleted (if the call wrote it), runtime enabled.
6. Given held and read-back shows the user disabled shake in Settings, When match ends, Then no enable call.
7. Given held, When app crashes and relaunches in the same boot, Then restore runs before anything else.
8. Given call returns non-zero, Then status error, journal cleared, no retry storm (backoff).
9. Given sleep during match, Then restore on sleep, reapply on wake if still frontmost.
10. Given feature off by default, When game starts, Then no calls at all.
11. Given SIGTERM while held, Then restore runs synchronously before exit.

### C. System shortcuts
1. Given ids 79, 81 enabled and 118 disabled, When match frontmost, Then journal {79, 81} then disable 79 and 81 only.
2. Given held {79, 81}, When game loses focus, Then 79, 81 re-enabled, journal cleared.
3. Given held, user disables 79 in Settings mid-match (plist enabled=false), When restore, Then 79 stays disabled.
4. Given plist lacks id 64 (default), When restore, Then 64 enabled.
5. Given record from another boot, When launch, Then record cleared with no calls.
6. Given record from same boot (crash), When launch, Then ids restored before menu shows.
7. Given held and an id reads enabled again, When tick, Then re-disable; after 3 in 60 s stop and warn.
8. Given ⌘Tab (1, 2) and screenshots, When match starts, Then never touched.
9. Given symbol missing, Then toggle hidden, no calls.
10. Given set call fails for one id, Then other ids still applied and the failing id is not journaled.
11. Given feature turned off while held, Then restore immediately.
12. Given lobby (client frontmost, no GameClient), Then nothing applied.

## 7. Spikes before coding (manual, on a test account or with restore script ready)
1. Practice Tool, native fullscreen: `killall Dock` mid-match; and apply at GameClient launch during loading. Does
   LoL lose focus/fullscreen? Decides A's policy.
2. `SLSPackagesDisableFindCursor`: effect immediate? pref written? read-back signature? survives logout?
3. `CGSSetSymbolicHotKeyEnabled`: ⌃←/⌃↑/⌃1 dead in game and keystroke delivered; state after app kill (stays) and
   after logout (expected reset); `…ForConnection` variant auto-revert on process exit.

## Sources
- Riot, Optimal settings for Mac players (disable Hot Corners and shake): https://support.riotgames.com/en-us/league-of-legends/performance/optimal-settings-for-mac-players
- Deadeye (hot corners + `SLSPackagesDisableFindCursor`): https://github.com/inulute/deadeye/blob/main/Sources/Deadeye/main.swift
- Gamely (hot corners + crash restore): https://github.com/rocavence/Gamely-app/blob/main/README.en.md
- AltTab (`CGSSetSymbolicHotKeyEnabled`, persists after quit, emergencyExit re-enable): https://github.com/lwouis/alt-tab-macos/blob/master/src/macos/api-wrappers/SkyLight.framework.swift , https://github.com/lwouis/alt-tab-macos/blob/master/src/main.swift
- LinearMouse KeyKit symbolic hotkey IDs: https://github.com/linearmouse/linearmouse/blob/main/Modules/KeyKit/Sources/KeyKit/SymbolicHotKey.swift
- CGSInternal CGSHotKeys.h: https://github.com/NUIKit/CGSInternal/blob/master/CGSHotKeys.h
- GameKeysForMac (CGEventTap blocking, shake via own domain): https://github.com/bak-libra26/GameKeysForMac
- Jamf, shake pref needs logout: https://community.jamf.com/general-discussions-2/disable-shake-to-locate-pointer-in-jss-5330
- MacRumors, shake pref: https://forums.macrumors.com/threads/disabling-shake-to-find-cursor.1892341
- Prior notes: lol-fun-test research/04-apple-game-mode/answer.md, analysis.md; local `dyld_info -exports` of SkyLight/CoreGraphics on 26.7.
