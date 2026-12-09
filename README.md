# SebLolUtils

A free macOS menu bar app that turns off mouse acceleration while a League of Legends match is on screen and turns it
back on afterwards.

**Why:** since patch 26.24 the game ignores its own "Use software mouse" option on macOS 14 and later, so macOS pointer
acceleration now reaches the game. Flicks of the same length move the cursor different distances. SebLolUtils does
what that option used to do, only during the match, and puts your settings back when the match ends.

![Menu while a match is running: Raw Mouse in Game is on](docs/images/menu-in-match.png)

*Rendered preview of the menu (generated from the app's menu model).*

## Features
**v0.1**
- **Raw Mouse in Game.** No pointer acceleration while the match window is in front; your normal settings everywhere
  else. Off until you turn it on.
- Launch at Login (optional).

**Roadmap** (not in the app yet)
- Cursor lock to the game window (useful with two monitors).
- Lag diagnostics: tell local Wi-Fi spikes apart from internet and background-traffic problems.
- Match profile: switch several settings together for the duration of a match.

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
4. Look for the mouse icon in the menu bar. **No icon on macOS 26?** Open **System Settings → Menu Bar** and turn
   SebLolUtils on. A menu bar manager such as Ice or Bartender may also hide it; the app still works. Hold ⌘ and drag
   the icon to move it.

The zip also contains `Read me first.txt` with these steps.

## Usage
Click the icon and turn on **Raw Mouse in Game**. That's all; the app follows the game from then on.

| You see | Meaning |
|---|---|
| "No game running" | Nothing to do. The app changes nothing. |
| "League client open" · "Applies when the match starts" | You're in the lobby. Acceleration stays as you set it. |
| "In match" · "Acceleration off · restores when the match ends" | The match is in front; acceleration is off for every mouse. The icon is filled. |
| "Paused while the game is in the background" | You switched away from the match; your settings are back until you return. |
| ⚠︎ rows | Something needs you; the row says the fix (Try Again, Restore Now, Open Login Items). The icon shows a badge. |

Hold **Option** while the menu is open (macOS 15 and later) for **Restore Pointer Settings Now** and
**Copy Diagnostic Info** (attach it to bug reports).

**Speed:** while the feature is active, the macOS **Tracking speed** slider no longer applies in game; movement is
1:1. If the cursor feels too fast or too slow, change League's in-game **Mouse Speed** or your mouse DPI, not the
macOS slider. If Riot makes "Use software mouse" work again, turn this toggle off; you won't need it.

<details>
<summary>More states</summary>

| | |
|---|---|
| ![No game](docs/images/menu-no-game.png) | ![Lobby](docs/images/menu-lobby.png) |
| ![Write failed](docs/images/menu-write-failed.png) | ![Restore pending](docs/images/menu-restore-pending.png) |
| ![Another app changes the mouse](docs/images/menu-conflict.png) | ![Option held](docs/images/menu-in-match-option.png) |
| ![Restored after a crash](docs/images/menu-restored-after-crash.png) | ![Menu bar icons: idle, active, needs attention](docs/images/menu-bar-icons.png) |

</details>

## How it works
- The app watches which app is in front (public `NSWorkspace` notifications; it only compares bundle identifiers).
- While the League match window (`com.riotgames.LeagueofLegends.GameClient`) is frontmost and the toggle is on, it
  sets `HIDMouseAcceleration` to `-1` on each mouse-type pointer device, which is what "Use software mouse" did. It
  changes each device, not your global setting, and remembers each device's previous value first.
- It puts the previous values back when the match ends, when the match loses focus, when you turn the toggle off,
  when you quit, when the Mac sleeps and when you switch users.
- Before each change it saves the values it will need to restore. If the app crashes or is killed, it restores them on
  its next launch, even with the toggle off. Unplugging and replugging the mouse (or restarting the Mac) also resets
  it, because macOS gives a newly connected device your normal settings.
- If another app keeps changing the same setting (some mouse utilities do), SebLolUtils stops and tells you instead
  of fighting it.

## Safety
- SebLolUtils never reads or writes the game's files, memory or network traffic, and never generates clicks,
  keystrokes or movement.
- It only changes one macOS setting per mouse, one you could change yourself (for example with `hidutil`), and puts
  it back.
- Riot Games has not reviewed this app. League on Mac ships Riot Vanguard, and we can't promise anything about
  anti-cheat decisions. Use it at your own risk.

## Privacy
- No network access, no telemetry, no analytics.
- One local file, `~/Library/Application Support/io.github.swojtyna.SebLolUtils/raw-mouse-recovery.json` (readable
  only by you), exists while devices are changed and is deleted after the restore. It holds the boot session id, a
  timestamp, and per device the registry id, the setting's name, the previous value and the vendor/product ids. No
  device names. The toggle states live in the app's standard preferences.

## Uninstall
1. Turn off Raw Mouse in Game and choose **Quit SebLolUtils** (quitting restores the mouse).
2. Delete `SebLolUtils.app` from Applications.
3. If you turned on Launch at Login, remove SebLolUtils under **System Settings → General → Login Items** if it is
   still listed.
4. Optional cleanup:
   ```bash
   rm -rf ~/Library/Application\ Support/io.github.swojtyna.SebLolUtils
   defaults delete io.github.swojtyna.SebLolUtils
   ```

If a mouse still feels wrong after a crash, open the app once (it restores on launch) or unplug and replug the mouse.

## Build from source
Requires Xcode with Swift 6.2 or later and SwiftLint (`brew install swiftlint`).
```bash
scripts/check.sh            # lint, build, unit tests, 0.04 s per-test gate
scripts/bundle.sh           # build/SebLolUtils.app and build/SebLolUtils.zip (ARCHS=arm64 for a faster local build)
scripts/render-previews.sh  # re-render the menu previews in docs/images/ (dev-only MenuPreviews target)
```

## Contributing
Issues and pull requests are welcome. Read `CLAUDE.md` and the notes in `.ai/` first (`rules.md`, `architecture.md`):
every feature is a toggle that is off by default and restores system state, the app never touches the game, and
**every unit test must finish in 0.04 s** or less (CI enforces it). Run `scripts/check.sh` before each commit.

## Legal
SebLolUtils is a free, unofficial fan project and uses no Riot Games assets.

SebLolUtils is not endorsed by Riot Games and does not reflect the views or opinions of Riot Games or anyone
officially involved in producing or managing Riot Games properties. Riot Games and all associated properties are
trademarks or registered trademarks of Riot Games, Inc.

## License
[MIT](LICENSE)
