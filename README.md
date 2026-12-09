# SebLolUtils

A free macOS menu bar app with small fixes that stop macOS getting in the way of League of Legends: no mouse
acceleration in a match, a cursor that stays in the game window, and no Hot Corners, Shake to Locate or Mission
Control popping up mid-fight. Every option is off until you turn it on, and every change is undone when the game ends
or the app quits.

**Why:** since patch 26.24 the game ignores its own "Use software mouse" option on macOS 14 and later, so macOS pointer
acceleration reaches the game and flicks of the same length move the cursor different distances. On 2026-12-09 Riot
acknowledged a critical macOS gameplay incident ([status page](https://status.riotgames.com/lol?region=eun1)). Until the game is fixed, SebLolUtils turns the macOS behaviour that
gets in the way off during a match and puts your settings back afterwards.

![Menu while a match is running, with five options on](docs/images/menu-in-match.png)

*Rendered preview of the menu (generated from the app's menu model).*

<details>
<summary>Welcome window and other menu states</summary>

![Welcome window shown on first launch](docs/images/welcome.png)

| | |
|---|---|
| ![No game](docs/images/menu-no-game.png) | ![Lobby](docs/images/menu-lobby.png) |
| ![Input Monitoring missing](docs/images/menu-permission.png) | ![Option held](docs/images/menu-in-match-option.png) |
| ![Write failed](docs/images/menu-write-failed.png) | ![Restore pending](docs/images/menu-restore-pending.png) |
| ![Another app changes the mouse](docs/images/menu-conflict.png) | ![Restored after a crash](docs/images/menu-restored-after-crash.png) |
| ![Menu bar icons: idle, active, needs attention](docs/images/menu-bar-icons.png) | |

</details>

## Features

| Option | What it does | Active when | Permission | Notes |
|---|---|---|---|---|
| **Raw Mouse in Game** | Turns off pointer acceleration for every mouse, what "Use software mouse" used to do | The match window is in front | None | The macOS Tracking speed slider no longer applies in game; change League's Mouse Speed or your mouse DPI instead |
| **Cursor Lock** | Keeps the cursor inside a lock area (default: the game window); useful with two displays | The match window is in front | Input Monitoring | Edge guard: moves the cursor back, never changes input. [Details](#cursor-lock-details) |
| **Disable Hot Corners** | Turns your Hot Corner actions off | The whole League session: from the client opening until the client and the game have both quit | None | Restarts the Dock once to apply and once to restore, never while the match is in front |
| **Disable Shake to Locate** | Stops the cursor growing when you shake or flick the mouse | The match window is in front | None | Private macOS call; shows "Not available on this version of macOS" if it is missing |
| **Block System Shortcuts** | Pauses Mission Control, Spaces, Spotlight/Launchpad and Notification Center shortcuts | The match window is in front | None | Pick groups under **Shortcuts to Block** (all on by default). ⌘Tab and screenshot shortcuts are never blocked. Private macOS call; the option is hidden if it is missing |
| **Restore League Cursor** *(Experimental)* | When the Mac arrow replaces the League cursor over the game window, presses **A** once to bring it back | The match window is in front | Accessibility | Opt-in with a confirmation. The only option that sends input. [Risks](#restore-league-cursor-risks) |

Plus **Launch at Login** (optional).

### Cursor Lock details
- **Edge guard.** When the cursor leaves the lock area, the app moves it back to the edge. Mouse events are only
  observed, never changed or created. Because of that, a very fast flick can show the cursor outside the area for one
  frame (~8 ms); a click at exactly that moment can land outside the game.
- **Lock Area** submenu: **Game Window** (default, follows the detected game window), **Whole Display**, centered
  sizes that fit the game's display (1280 × 720, 1600 × 900, 1920 × 1080, 2560 × 1440) and **Custom…** (width ×
  height, centered or at an offset). The area is fitted to the display. When your display layout changes, the area
  goes back to the game window.
- **Keep 2 pt Off Top & Shared Edges** (in the same submenu, off by default): keeps the cursor 2 points away from the
  top edge and from edges next to another display. That avoids the edge contact that triggers the League cursor bug,
  but disables edge camera pan on those edges.
- If you are holding a mouse button when the match comes to the front, the lock starts once you release it.

### Restore League Cursor risks
League on macOS sometimes leaves the Mac arrow instead of its own cursor. This option is off by default and asks
**Turn On / Cancel** the first time you enable it. Read this first:
- It sends a synthetic key press to the game. Riot's anti-cheat stance on that is unknown. Use it at your own risk.
- It presses the key in the **A position**: on AZERTY that is Q, and if you rebound attack-move the press does
  whatever that key does in your setup. Your next left click becomes attack-move, and the press may type "a" if chat
  is open.
- It presses only while the game is frontmost and owns the window under the pointer, the pointer is below the 40 pt
  strip at the top of the screen, and no mouse button is held; at most once every 5 seconds. If the arrow is still
  there after 3 presses within a minute, it stops and shows **Try Again**.

## Install
1. Download **[SebLolUtils.zip](https://github.com/swojtyna/SebLolUtils/releases/latest/download/SebLolUtils.zip)**
   (always the latest release). Requires macOS 14 or later, Apple silicon or Intel.
2. Unzip it and move `SebLolUtils.app` to **Applications** before you open it. Launch at Login does not work for a
   copy opened from Downloads.
3. Open it. macOS warns you because the app is not notarized by Apple (that costs USD 99 a year), not because
   anything was detected.
   - **macOS 15 and later:** double-click the app and click **Done** on the "Not Opened" dialog. Open
     **System Settings → Privacy & Security**, scroll to **Security** and click **Open Anyway**. Click
     **Open Anyway** again in the dialog and enter your password.
   - **macOS 14:** right-click (or Control-click) the app, choose **Open**, then click **Open**.
   - **Or, in Terminal:**
     ```bash
     xattr -dr com.apple.quarantine /Applications/SebLolUtils.app
     ```
4. A welcome window lists the options. Then look for the mouse icon in the menu bar. **No icon on macOS 26?** Open
   **System Settings → Menu Bar** and turn SebLolUtils on. A menu bar manager such as Ice or Bartender may also hide
   it; the app still works. Opening the app again while it runs brings the welcome window back.

The zip also contains `Read me first.txt` with these steps.

## Permissions
Four options need no permission. Two do, and macOS asks only when you turn that option on:

| Option | Permission (System Settings → Privacy & Security) | Why |
|---|---|---|
| Cursor Lock | **Input Monitoring** | To see where the pointer moves. It never reads typing and never changes input |
| Restore League Cursor | **Accessibility** | macOS lists permission to send a key press here. Used only to press A |

- **Grant:** turn the option on and accept the macOS prompt, or click the ⚠︎ **Allow … for …** row in the menu, which
  opens the right page in System Settings. The app checks every second and starts the option once it is allowed; no
  relaunch needed. (If macOS reports the grant only to a fresh process, the app relaunches itself once.)
- **Revoke:** switch SebLolUtils off on that System Settings page. The option stops and the menu shows the ⚠︎ row.
- **After an update:** releases are signed with a stable project certificate (self-signed, not Apple-issued), so
  macOS keeps these permissions across updates. Only when moving from an older build may you need to remove
  SebLolUtils from the list (−) once and allow it again. Builds you make yourself are ad-hoc signed unless you set
  `SIGN_IDENTITY`.

## Usage
Click the menu bar icon and turn on the options you want. The app follows the game from then on. The menu has three
groups: **Mouse** (Raw Mouse in Game, Cursor Lock), **Stop macOS interrupting** (Disable Hot Corners, Disable Shake to
Locate, Block System Shortcuts) and **Experimental** (Restore League Cursor). The top line says "No game running",
"League client open" or "In match", and each option's subtitle says what it is doing ("Applies when the match starts",
"Acceleration off · back when the match ends", "Paused while the game is in the background", …). The icon is filled
while something is changed and gets a badge when a ⚠︎ row needs you; the row names the fix (Try Again, Restore Now,
Allow …).

**Option-click** (hold Option while the menu is open, macOS 15 and later): an active option is replaced by
**Restore Mouse Acceleration Now**, **Restore Hot Corners Now** or **Restore Shake to Locate Now**, which gives the
setting back for the rest of the match (Hot Corners: the League session), and **About** becomes
**Copy Diagnostic Info** (attach it to bug reports).

## How it works
The app watches which app is in front with public `NSWorkspace` notifications and compares bundle identifiers
(`com.riotgames.LeagueofLegends.GameClient` for the match, the League client for the lobby). It never looks inside the
game. Before it changes a setting that outlives the app, it writes what it needs to restore to a small journal file
(see [Privacy](#privacy)). If the app crashes or is killed, it restores on the next launch, even with the option off.

- **Raw Mouse in Game:** sets `HIDMouseAcceleration` to `-1` on each mouse-type pointer device (per device, not your
  global setting) after saving each previous value. Restored when the match ends or loses focus, when you turn the
  option off, quit, the Mac sleeps or you switch users. Unplugging the mouse or restarting the Mac also resets it. If
  another app keeps changing the same setting, it stops and tells you instead of fighting.
- **Cursor Lock:** a listen-only event tap on its own thread sees mouse moves; when the cursor leaves the area,
  `CGWarpMouseCursorPosition` puts it back on the edge. The game window comes from `CGWindowListCopyWindowInfo` (no
  Screen Recording needed). Nothing to restore: the tap ends with the match, the option or the app. Geometry derived
  from [cataclysm](https://github.com/heyitaki/cataclysm) (MIT, see `THIRD_PARTY_NOTICES.md`).
- **Disable Hot Corners:** writes the Dock's Hot Corner preferences (`com.apple.dock`, what System Settings writes) and
  restarts the Dock so it reads them. Restored when League has fully quit, when you turn the option off, or when you
  quit the app (then even mid-match). After a crash it restores on the next launch, even after a reboot, but only
  corners that still hold the value the app wrote. Left alone if your organization manages these settings.
- **Disable Shake to Locate:** private SkyLight call `SLSPackagesDisableFindCursor`, which sets the
  `CGDisableCursorLocationMagnification` preference. Left alone if shake is already off. The preference survives a
  reboot, so its journal does too; it is restored only if the value is still what the app wrote, and a journal older
  than a week is dropped. If the private call is gone, the preference is written back and applies at the next login.
- **Block System Shortcuts:** private WindowServer call `CGSSetSymbolicHotKeyEnabled` on the hot keys of the chosen
  groups. Restore puts back your own saved state from System Settings, not a blind "on". The effect ends at logout
  anyway.
- **Restore League Cursor:** polls the public `NSCursor.currentSystem` 4 times a second while the match is in front and
  the pointer is over the game window. After the League cursor has been seen and the arrow then shows on 2 polls in a
  row, it checks that the game is frontmost and owns the window under the pointer, then posts one A key down + up with
  `CGEvent`. It changes no setting, so it has no journal.

The private calls (SkyLight find-cursor, CGS symbolic hot keys) are resolved at runtime with `dlsym`, so a macOS
update that removes them disables that option instead of crashing the app.

## Safety
- SebLolUtils never reads or writes the game's files, memory or network traffic, and never injects anything into it.
- It changes macOS settings you could change yourself, and puts them back.
- Cursor Lock only observes mouse events and moves the cursor back to the edge; it never changes or creates events.
- **The single exception** is Restore League Cursor: opt-in, off by default and behind a confirmation, it sends one
  synthetic A key press when the cursor breaks.
- Riot Games has not reviewed this app. League on Mac ships Riot Vanguard, and we can't promise anything about
  anti-cheat decisions. Nothing here means "Vanguard-safe". Use it at your own risk.

## Privacy
- No network access, no telemetry, no analytics.
- Recovery journals live in `~/Library/Application Support/io.github.swojtyna.SebLolUtils/` (folder 0700, files 0600,
  readable only by you). Each exists only while something is changed and is deleted after the restore:

  | File | Contents | Survives a reboot |
  |---|---|---|
  | `raw-mouse-recovery.json` | Boot session id, timestamp, per device: registry id, setting name, previous value, vendor/product ids. No device names | No (cleared without changes) |
  | `hotCorners-recovery.json` | Boot session id, each disabled corner with its previous action and modifier | Yes |
  | `shake-to-locate-recovery.json` | Boot session id, the previous preference, when it was saved | Yes (dropped after a week) |
  | `system-shortcuts-recovery.json` | Boot session id, the ids of the hot keys the app turned off | No (cleared without changes) |

  An unreadable journal is renamed to `<name>.corrupt-<timestamp>` (only the newest is kept) and never guessed from.
- Option states, the lock area and the shortcut groups live in the app's standard preferences
  (`io.github.swojtyna.SebLolUtils`).
- Optional debug log, off by default: `defaults write io.github.swojtyna.SebLolUtils CursorLockDebugLog -bool true`
  makes Cursor Lock record every correction (uptime, from and to coordinates) in
  `~/Library/Logs/io.github.swojtyna.SebLolUtils/cursor-lock.csv` (0600, moved to `cursor-lock.1.csv` past 5 MB). It
  is not deleted automatically.

## Uninstall
1. Choose **Quit SebLolUtils**. Quitting restores everything it changed.
2. Delete `SebLolUtils.app` from Applications.
3. If you turned on Launch at Login, remove SebLolUtils under **System Settings → General → Login Items** if it is
   still listed.
4. Optional cleanup:
   ```bash
   rm -rf ~/Library/Application\ Support/io.github.swojtyna.SebLolUtils
   rm -rf ~/Library/Logs/io.github.swojtyna.SebLolUtils
   defaults delete io.github.swojtyna.SebLolUtils
   ```
5. Optional: remove SebLolUtils from **Input Monitoring** and **Accessibility** in System Settings → Privacy & Security
   (select it, click −).

If something still looks changed after a crash, open the app once (it restores on launch). By hand: unplug and replug
the mouse (acceleration); System Settings → Desktop & Dock → Hot Corners; System Settings → Accessibility → Display →
"Shake mouse pointer to locate"; log out (system shortcuts).

## Build from source
Requires Xcode with Swift 6.2 or later and SwiftLint (`brew install swiftlint`).
```bash
scripts/check.sh            # lint, build, unit tests, 0.04 s per-test gate
scripts/bundle.sh           # build/SebLolUtils.app and build/SebLolUtils.zip (ARCHS=arm64 for a faster local build)
scripts/render-previews.sh  # re-render the previews in docs/images/ (dev-only MenuPreviews target)
```

## Contributing
Issues and pull requests are welcome. Read `CLAUDE.md` and the notes in `.ai/` first (`rules.md`, and
`architecture.md` with its ADR log): every feature is a toggle that is off by default and restores system state, the
app never touches the game (one documented opt-in exception, ADR-022), and **every unit test must finish in 0.04 s**
or less (CI enforces it). SwiftLint runs in strict mode; run `scripts/check.sh` before each commit.

## Legal
SebLolUtils is a free, unofficial fan project and uses no Riot Games assets.

SebLolUtils is not endorsed by Riot Games and does not reflect the views or opinions of Riot Games or anyone
officially involved in producing or managing Riot Games properties. Riot Games and all associated properties are
trademarks or registered trademarks of Riot Games, Inc.

## License
[MIT](LICENSE)
