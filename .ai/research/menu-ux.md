# Menu bar UX survey and proposed v0.1 menu

Date: 2026-12-09. Input for the menu/UI decision in `architecture.md`.
Sources were read on that date: public source code was cloned and grepped where it exists, otherwise README files and screenshots. Rows marked (doc) come from documentation or screenshots only.

## 1. Survey

| App | Menu pattern (what they actually do) | What we copy |
|---|---|---|
| **Apple HIG, menu bar extras** ([HIG](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar#Menu-bar-extras)) | "Display a menu, not a popover, when people click your menu bar extra" unless the content is too complex. Template icon or SF Symbol (24 pt bar). "Let people, not your app, decide" whether the extra is shown. Don't rely on the extra being visible: the system hides extras when the bar is crowded. | Plain menu, not a window. Template glyph. Never treat the icon as the only place an error is reported. |
| **SwiftUI `MenuBarExtra`** ([docs](https://developer.apple.com/documentation/swiftui/menubarextra)) | `.menu` style is the default and is a real NSMenu. `.window` is meant for "more complex or data rich" content. A menu-bar-only app is terminated when the user removes the extra. `isInserted:` binding. `LSUIElement` hides the Dock icon. | `.menu` style with `LSUIElement=YES`. Removing the extra quits the app, and quitting runs restore. |
| **Cataclysm** ([repo](https://github.com/heyitaki/cataclysm), [screenshot](https://github.com/heyitaki/cataclysm/blob/main/assets/dropdown.png)). Closest competitor: LoL cursor lock, acceleration off, scroll invert | `.window` panel, used only because its sliders don't render in `.menu`. Header row shows name, version and a master **switch**. Features are **checkboxes**. A failed feature shows a red "failed" caption and reads unchecked. While Accessibility is missing, a warning row "Grant Accessibility access…" opens a one-screen onboarding (Grant / Open Settings / Relaunch). A warning row appears when the crash-recovery watcher isn't registered. "Advanced" is a second page. Launch at login checkbox, then Quit. No update check: the version is shown for bug reports. Icon is 40% alpha when off, a dotted ring when idle, and a **solid ring while the lock is holding**. Acceleration needs no permission grant (source comment in `CataclysmApp.swift`). | Inline warning rows that do something when clicked. A "failed" state that never shows a checked box. Icon fills in only while the app is actively changing the system. Version in the header. Crash-recovery health shown in the menu. **Avoid:** the master switch (we have one feature, so it duplicates the toggle) and the window style (we have no sliders). |
| **AWDLControl** ([repo](https://github.com/james-howard/AWDLControl)). Disables AWDL only while a game is frontmost | NSMenu. The **first item is a disabled status line with the game's app icon**: "Active for League of Legends", "Previously Active for…", "No Active Games", "Connected via Ethernet", "Helper Inactive". Modes are **radio checkmarks** (Game Mode / AWDL On / AWDL Off). Sends a notification when it engages or releases. **Removing the icon quits the app on purpose**, so it can never keep changing the system invisibly. Option-click reveals a hidden "Hide AWDL Control" item. | Status line as the first item, with the LoL icon when a game is detected. Wording in the "Active for X" style. Quit on removal for the same reason. Option-key items for power-user extras. |
| **Ping Warden** ([repo](https://github.com/oliverames/ping-warden), [menu screenshot](https://github.com/oliverames/ping-warden/blob/main/docs/images/menu-bar-4.3.2.png)). Successor of AWDLControl, paid | NSMenu: "Status: Protected" (disabled) / Show Live Metrics / Open Dashboard… / **"Turn Off Ping Protection"** (action named by what it will do, not a checkbox) / "Pause for 10 Minutes" / Settings… ⌘, / Check for Updates… (Sparkle) / Help / About / Quit ⌘Q. Icon switches between `antenna.radiowaves.left.and.right` and the `.slash` variant. | Group order: status, actions, then app items (Settings, Updates, About, Quit). SF Symbol variants for icon states. **Not copied:** dashboard and live metrics (that belongs to lag diagnostics, later). |
| **LinearMouse** ([repo](https://github.com/linearmouse/linearmouse), `LinearMouse/UI/StatusItem.swift`) | Small NSMenu: "LinearMouse Settings…" ⌘, / Config ▸ / **Start at login (checkmark)** / "Settings for <frontmost app>…" / Quit ⌘Q. All real configuration lives in a Settings window. Battery level can show as text next to the icon. Polls Accessibility until it is granted, then sets itself up. Launch-at-login checkmark re-reads `SMAppService` status because "the publisher forwards the requested value even when the registration lands at `.requiresApproval`". Sparkle updates. | Launch at login as a checkmark item that shows the **real** `SMAppService` state. Poll for permission and continue automatically when it is granted, with no relaunch. |
| **AltTab** ([repo](https://github.com/lwouis/alt-tab-macos), `src/Menubar.swift`, `PermissionsWindow.swift`) | Menu items: Show / Settings… / Check for updates… / **Check permissions…** / About / Debug Logs / Send feedback… / Quit. A permissions window lists each permission with a one-line reason and its own "Grant permission" button, plus a "Continue without…" degrade path. A menu callout says "AltTab is running without Screen Recording permissions. Thumbnails won't show." | Give each permission one sentence explaining why it's needed. Name the feature that is degraded. Offer a way to continue without the permission. |
| **Rectangle** ([repo](https://github.com/rxhanson/Rectangle)) | Long NSMenu of actions with shortcuts. A dynamic "Ignore <frontmost app>" checkmark. Preferences window. Sparkle. Accessibility onboarding window on first launch. | Item titles that change with context. Checkmark items for on/off. |
| **Stats** (exelban) ([repo](https://github.com/exelban/stats)) | One status item per module. Each opens a **popup window**, and a sidebar Settings window holds per-module options. Checks for updates against GitHub releases (`Kit/plugins/Updater.swift`). README warns that on macOS 26 the app must be allowed in **System Settings → Menu Bar**, or the icon never appears. | Update check against GitHub Releases (`/releases/latest`) when we add it. Document the macOS 26 Menu Bar privacy switch in the README and FAQ. |
| **MonitorControl** ([repo](https://github.com/MonitorControl/MonitorControl)) | NSMenu with sliders as custom views, Settings… ⌘, Quit ⌘Q. Observes `statusItem.isVisible`: if the user hides the icon, opening the app again shows Settings. | If we ever allow hiding the icon, reopening the app must bring it back. Not in v0.1. |
| **Amphetamine** ([App Store](https://apps.apple.com/app/amphetamine/id937984704)) (doc) | Icon (a pill) is **filled while a session is active** and empty otherwise. The menu's top lines show the session state and time remaining. "Start New Session ▸" / "End Session" / Quick Preferences ▸ / Settings window. Optional notifications when a session starts or ends. | "Temporarily active" pattern: the icon fills only during a session, and a status line says what is active and when it ends ("until match ends"). |
| **Ice / Bartender** ([Ice](https://github.com/jordanbaird/Ice)) (doc) | These manage *other apps'* extras. Users hide most icons. | Assume our icon may be hidden behind Ice. Important events (a restore failure) must also reach the user another way: a one-time notification or an alert at launch. |
| **iStat Menus** ([site](https://bjango.com/mac/istatmenus/)) (doc) | Rich dropdown windows. A separate Settings app with per-item configuration. | Nothing for v0.1. It is the reference for a later diagnostics dropdown. |
| **Hand Mirror** ([site](https://handmirror.app)) (doc) | Clicking the icon opens a popover with the camera view. Settings live behind a gear button. | Nothing for v0.1. A popover only makes sense for live visual content, which a later post-match report could be. |

### Takeaways
1. **Menu (`.menu` style / NSMenu), not a window.** Every app whose content is mostly toggles and actions uses one (AWDLControl, Ping Warden, LinearMouse, AltTab, Rectangle). Windows appear only when sliders or charts are needed.
2. **The first item is a disabled status line** saying what the app sees and what it is doing right now (AWDLControl, Ping Warden, Amphetamine).
3. **Checkmark items for persistent toggles.** A switch is used only as a master toggle inside a window (Cataclysm).
4. **The icon changes only while the app is actively changing system state** (Cataclysm's solid ring, Amphetamine's filled pill, Ping Warden's slash). It stays neutral otherwise.
5. **Errors and missing permissions appear as clickable rows inside the menu**, worded as the action that fixes them (Cataclysm, AltTab). Ask for a permission only when a feature that needs it is turned on.
6. **Removing the icon quits the app and restores state** (AWDLControl, plus the `MenuBarExtra` default). That fits our rule 3.
7. **Fixed footer:** Launch at Login ✓ / (Check for Updates…) / About / Quit ⌘Q.

## 2. Decisions for v0.1

- **Style:** `MenuBarExtra` with `.menuBarExtraStyle(.menu)` and `LSUIElement=YES`. If live updates while the menu is open turn out flaky in SwiftUI's `.menu`, fall back to `NSStatusItem` + `NSMenu` with `menuNeedsUpdate(_:)`. The menu is a **pure function** `MenuModel.items(state) -> [MenuItemSpec]`, unit-tested under 0.04 s per test (rule 1), and the view layer only renders it.
- **Coming-soon features are not shown at all.** Disabled "coming soon" items read as broken, pad the menu, and can't be tested. The README roadmap is the place for them. Add each feature's row when it ships.
- **No master switch.** With one feature, the feature toggle is the master switch. Revisit at 3+ features ("Pause All Until Match Ends").
- **No Settings window in v0.1.** Everything fits in the menu. Add one when a feature needs non-boolean options (a cursor-lock monitor choice, diagnostics targets) or there are more than about 3 features.
- **Permissions:** raw mouse (writing the HID pointer-acceleration property, as Cataclysm does) probably needs **no TCC permission**. Confirm with a spike. Game detection via `NSWorkspace` needs none either. So v0.1 most likely never asks. The "permission missing" mockup below is the generic pattern, needed for cursor lock (Accessibility) and as a fallback if the spike proves otherwise.
- **Launch at login:** a checkmark backed by `SMAppService.mainApp`, showing the real status. Show the `.requiresApproval` status as a row that opens Login Items. Off by default, like every other toggle.
- **Updates:** v0.1 shows the version in About and on the status line's tooltip, with no auto-update (as Cataclysm does). v0.2 adds "Check for Updates…" via Sparkle, or a GitHub `/releases/latest` check as in Stats.
- **Notifications:** off in v0.1. Exception: a restore that failed or happened after a crash is reported once by an alert at launch, because the icon may be hidden by Ice or Bartender.
- **Removing the icon** quits the app, and quitting restores state.

## 3. Proposed v0.1 menu, by state

Notation: `✓` is a checkmark item, `—` a separator, *(gray)* a disabled informational line, `⌥` an item revealed by holding Option. The second line under the toggle is an `NSMenuItem.subtitle` (macOS 14.4+). On older systems, put the text on a disabled line instead.

### A. No game running (feature off: first launch)
```
┌───────────────────────────────────────┐
│ No game running              (gray)   │
│ ───────────────────────────────────── │
│   Raw Mouse in Game                   │
│   Turns off acceleration during a     │
│   match, restores it after   (subtitle)│
│ ───────────────────────────────────── │
│   Launch at Login                     │
│   About SebLolUtils                   │
│   Quit SebLolUtils               ⌘Q   │
└───────────────────────────────────────┘
```

### B. No game running (feature on: armed)
```
│ No game running              (gray)   │
│ ───────────────────────────────────── │
│ ✓ Raw Mouse in Game                   │
│   Waiting for a match        (subtitle)│
│ ───────────────────────────────────── │
│ ✓ Launch at Login                     │
│   About SebLolUtils                   │
│   Quit SebLolUtils               ⌘Q   │
```

### C. League client open (lobby)
```
│ [LoL icon] League client open (gray)  │
│ ───────────────────────────────────── │
│ ✓ Raw Mouse in Game                   │
│   Applies when the match starts       │
│ ───────────────────────────────────── │
│ ✓ Launch at Login                     │
│   About SebLolUtils                   │
│   Quit SebLolUtils               ⌘Q   │
```

### D. In match, feature active (temporarily changing the system)
```
│ [LoL icon] In match           (gray)  │
│ ───────────────────────────────────── │
│ ✓ Raw Mouse in Game                   │
│   Acceleration off · restores when    │
│   the match ends             (subtitle)│
│ ⌥ Restore Pointer Settings Now        │
│ ───────────────────────────────────── │
│ ✓ Launch at Login                     │
│   About SebLolUtils                   │
│   Quit SebLolUtils               ⌘Q   │
```
- Unchecking during a match restores immediately. Checking during a match applies immediately.
- Quit during a match restores first. The item stays "Quit SebLolUtils", with no confirmation dialog: quitting is safe.
- With the feature off in a match, the status line still says "In match" and the subtitle reads "Off · your settings are untouched".

### E. Permission missing (generic; v0.1 only if the spike shows one is needed)
```
│ [LoL icon] In match           (gray)  │
│ ───────────────────────────────────── │
│ ⚠︎ Raw Mouse needs Accessibility…     │  → opens a one-screen sheet: why (1 sentence),
│ ───────────────────────────────────── │    [Open System Settings], status polled every
│   Raw Mouse in Game        (disabled) │    1 s, closes itself when granted (no relaunch)
│   Needs permission           (subtitle)│
│ ───────────────────────────────────── │
│   Launch at Login                     │
│   …                                   │
```
- The toggle stays enabled until the user turns it on. Turning it on is what triggers the request (just-in-time, not at first launch).
- While permission is missing, the row reads unchecked and disabled. The stored preference is kept, so the checkmark comes back once the permission is granted (Cataclysm's rule).

### F. Feature error
Apply failed (HID property write rejected, no mouse found, value unreadable):
```
│ [LoL icon] In match           (gray)  │
│ ───────────────────────────────────── │
│ ⚠︎ Raw Mouse couldn't turn off        │
│   acceleration · Try Again            │  → retry; ⌥ variant: "Copy Diagnostic Info"
│ ───────────────────────────────────── │
│   Raw Mouse in Game                   │  (unchecked while failed; preference kept)
│   Failed – your settings are unchanged│
│ ───────────────────────────────────── │
│ …footer…                              │
```
Restore failed (worse, because the user's system stays modified). This is also reported with an alert at launch or when the match ends:
```
│ ⚠︎ Pointer settings not restored ·    │
│   Restore Now                         │  → retries; on 2nd failure shows manual steps
│ ───────────────────────────────────── │    (System Settings → Mouse → Tracking speed)
│ ✓ Raw Mouse in Game                   │
│   Restore pending                     │
```
Recovered after a crash (one-time, shown at next launch then cleared):
```
│ ✓ Restored pointer settings after     │
│   SebLolUtils quit unexpectedly (gray)│
```

### Item rules
- Status line texts: `No game running` / `League client open` / `In match`. Show the LoL app icon as the item image when the client or game is detected, as AWDLControl does.
- Warning rows go between the status line and the features, start with ⚠︎, are clickable, and are worded as the fix.
- The feature row title never changes. The subtitle carries the live state, so the user always finds the toggle in the same place.
- Option-key extras (`⌥`): "Restore Pointer Settings Now" and "Copy Diagnostic Info" (version, macOS, state machine state, last error) for bug reports.
- The About item opens the standard About panel: version, GitHub link, and the Riot "not endorsed" disclaimer.

## 4. Menu bar icon states

A custom template glyph (a cursor arrow, or an SF Symbol such as `cursorarrow.motionlines` as a placeholder). It is monochrome, so the system tints it. Never use color in the bar.

| State | Icon | Why |
|---|---|---|
| No game / lobby, feature off or armed | Outline glyph | Neutral. The app isn't changing anything. |
| In match, raw mouse applied | **Filled** glyph (`cursorarrow.motionlines` → `.fill`-style variant) | "Temporarily active" (Cataclysm's solid ring, Amphetamine's pill) |
| Permission missing / error / restore pending | Outline glyph + small **exclamation badge** (`exclamationmark` overlay, still template) | Draws attention without color. The text lives in the menu. |

No game-state indicator in the icon (lobby looks the same as no game). Lobby versus none matters only inside the menu. Set the accessibility description per state ("SebLolUtils, raw mouse active").

## 5. Settings window (not in v0.1)

Add one in v0.2 or later when cursor lock and diagnostics ship. SwiftUI `Settings` scene, "Settings…" ⌘, in the menu footer, tabs:
- **General:** Launch at Login, Check for updates automatically, Show notifications when a feature turns on or off.
- **Raw Mouse:** optional linear pointer speed (macOS 14+, the Cataclysm-style slider), "Also during Practice Tool / custom games".
- **Cursor Lock:** which display / game window, toggle hotkey.
- **Diagnostics:** ping targets, background-traffic threshold, post-match report on/off.
- **Permissions:** one row per permission with its status and an [Open System Settings] button (AltTab pattern).

At that point the menu keeps one checkmark row per feature plus "Pause All Until Match Ends". Options stay in the window.
