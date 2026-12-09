# Prior art: macos-windows-lol-tui and lot_macOS (2026-12-09)

Read-only review of shallow clones (nothing built or run). Both repos: MIT, 0 stars, 0 issues, single-night projects
(TUI: created and last pushed 2026-09-21; lot: 2026-11-01). Neither one touches LoL files.

## 1. mnsosa/macos-windows-lol-tui

An animated Bun/OpenTUI installer (`src/installer.ts`, ~220 lines) with three modules. It runs nothing in the
background itself. It installs third-party apps and writes their config files.

| Module | What it changes |
|---|---|
| Mouse | `brew install --cask linearmouse` if missing, then **overwrites** `~/.config/linearmouse/linearmouse.json` with one scheme: `{if: {device: {category: "mouse"}}, pointer: {disableAcceleration: true}}`, then restarts LinearMouse. The setting applies globally, all the time, not only during a match. |
| Rift (LoL) | `brew install --cask karabiner-elements`, then merges a complex rule into the selected profile of `~/.config/karabiner/karabiner.json`. While the frontmost app is `com.riotgames.LeagueofLegends.GameClient`: left/right Command → left/right Option, and Option+Tab → Command+Tab. |
| Desktop | The same kind of Karabiner rule outside LoL (`frontmost_application_unless`): Left Ctrl → Cmd, Left Cmd → Ctrl, Right Cmd → Option. |

- **What "Windows-like mouse" means:** only no pointer acceleration, done by LinearMouse. Nothing about scrolling or
  buttons.
- **Input path:** Karabiner grabs the keyboard and sends remapped events through its DriverKit virtual HID keyboard,
  so the game receives synthetic keyboard input. LinearMouse also uses event taps and its own pointer handling.
- **Game files:** never touched. The README says outright that the installer does not edit `input.ini`.
- **Restore:** a timestamped backup is written to `~/.config/macos-windows-lol-tui/backups/<ts>/`, and running it again
  gives the same result. There is **no uninstall** and nothing restores the backup automatically. The LinearMouse
  config is replaced outright, not merged, so the user's own LinearMouse schemes are lost until they restore the
  backup by hand.
- **Worth noting:** `src/diagnostics.ts` has a read-only checklist: whether the apps are installed, whether
  `disableAcceleration` is present, whether Karabiner's `virtual_hid_keyboard_ready` is set (in
  `/Library/Application Support/org.pqrs/tmp/karabiner_grabber_manipulator_environment.json`), and whether each
  managed rule is installed, found by its rule description.

## 2. and-riu/lot_macOS ("League of Trackpad")

A single Swift file (`Sources/lot.swift`, 152 lines). `install.sh` builds it with `swiftc`, copies it to
`~/Library/Application Support/lot_macOS/lot` and installs the LaunchAgent `io.github.and-riu.lot` (RunAtLoad,
KeepAlive). It needs Accessibility permission. `uninstall.sh` boots out the agent and deletes the plist and the
binary. It does not change any system defaults.

**Measured problem** (from `docs/DEVLOG.md`, real match logs):
- macOS turns a two-finger tap into a right click whose down and up are only **0.15–0.47 ms** apart. The game polls
  once per frame, so it never sees the button held down.
- Lift to click takes a median of **370 ms**, sometimes more than 1 s. That is the tap recognizer's delay.
- **36 %** of fast taps are dropped (35 of 97).
- Smart Zoom (`com.apple.trackpad.twoFingerDoubleTapGesture`) adds more waiting, because macOS holds off in case a
  second tap is coming.

**Mechanism:**
1. Reads raw touch frames through the private `MultitouchSupport` framework (`MTDeviceCreateList`,
   `MTRegisterContactFrameCallback`), with a hard-coded 96-byte record layout. A tap is a pair of fingers that landed
   within 150 ms of each other, each touched for less than 250 ms and moved less than 4 % of the pad.
2. When the first finger lifts, it **posts a synthetic right click** (`CGEvent.post(.cgSessionEventTap)`, held for
   25 ms, tagged with a magic `eventSourceUserData`).
3. An active `CGEventTap` swallows macOS's own late tap-click. A down/up pair less than 5 ms apart is dropped, but only
   while lot "owes" a duplicate, i.e. within 1.5 s of one of its own clicks. Every other right click is held back
   5 ms and then posted again.
4. Only active while the game client is frontmost (NSWorkspace activation notifications).

- **Anti-cheat:** the README says Vanguard might flag it and the user takes that risk. **Violates our rule 2**
  (synthetic input, plus active filtering of the input the game receives).
- **Lesson from its shipped bug:** an early version decided "no fingers on the trackpad means a late tap" and dropped
  every right click from an external mouse. The fix was to filter only by what it knows it sent (the owed count),
  never by what is missing.

## Ideas for SebLolUtils

1. **Trackpad two-finger tap → right click in game: not doable within rule 2.** The game ignores the tap because the
   click is shorter than one frame. The only fix is to make or stretch mouse events (synthetic input or an active
   event tap). No macOS setting changes how long the click lasts. *Do not adopt.* At most, show an info row: "Trackpad
   taps are too short for the game; press to click."
2. **"Smart Zoom off in match" toggle (possible, small).** Turning off the two-finger double-tap gesture during a match
   cuts the delay before right clicks from trackpad taps or presses, according to lot's devlog. This is a user setting
   (`com.apple.AppleMultitouchTrackpad` / `com.apple.driver.AppleBluetoothMultitouch.trackpad`
   `TrackpadTwoFingerDoubleTapGesture`, plus `com.apple.trackpad.twoFingerDoubleTapGesture` in the global domain).
   Risk: writing the defaults may not take effect live. System Settings also notifies the driver, so a spike is
   needed to find a public or documented way to apply it live. It must follow the crash-safe persist/restore pattern
   of rule 3. Benefit is low; nice to have.
3. **"Command acts as Alt in game" toggle without Karabiner (possible, needs a spike).** Use built-in HID key remapping
   (`hidutil property --set '{"UserKeyMapping":[...]}'`, or the IOHIDEventSystemClient `UserKeyMapping` property per
   keyboard). This is the same mechanism as System Settings → Keyboard → Modifier Keys, so the key reaches the game as
   a real Option key from the HID driver, not a posted event. The mapping is not persistent, so it clears itself on
   reboot. Risks:
   - It must read, merge and restore any mapping the user already has. Modifier Keys and Karabiner both use it.
   - With Cmd mapped to Option, Cmd+Tab stops working in the match, and hidutil cannot remap chords. Remap only the
     left Command key and say so.
   - Karabiner, if present, already grabs the device. Detect that and report a conflict.
4. **Conflict detection and diagnostic info.** Extend Copy Diagnostic Info and the conflict detector to report
   LinearMouse (`disableAcceleration` overlaps Raw Mouse), Karabiner rules scoped to the GameClient, and a running
   `lot` LaunchAgent or BetterTouchTool. All of it read-only, like the TUI's diagnostics sidebar.
5. **Process lessons:** measure with a listen-only logger before you fix anything, and filter by known state, never
   by missing state.

## Risks if we copied either one
- lot: private framework with a fixed struct layout (could break in any macOS update), synthetic input (Vanguard),
  KeepAlive agent, and Accessibility permission lost on every rebuild.
- TUI: a global, permanent acceleration change with no restore, an overwritten LinearMouse config, two third-party
  drivers, and no uninstall.
