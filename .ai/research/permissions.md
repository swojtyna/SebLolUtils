# Permission detection (TCC): what macOS really does (2026-12-09, rev. 2)

Problem: after granting Accessibility (Restore League Cursor) or Input Monitoring (Cursor Lock) in System Settings, the
menu kept showing "⚠︎ Allow …" and the user had to restart the app several times before it worked. Two earlier fixes
(AXIsProcessTrusted + CGPreflight, then IOHIDCheckAccess + notifications + a "remove and add" hint) did not help.

This revision is based on **this Mac's own tccd log** (`/usr/bin/log show --predicate 'process == "tccd"' --info
--debug`, 2026-12-09 19:50–20:50, parsed in the session scratchpad) plus the current source of mature apps. Apple
Developer Forums still block automated fetching, so forum claims come from search excerpts ("reported").

## Answers

### 1. Which TCC service each action needs, and do we ask for the wrong one?
- **Posting a key (`CGEvent.post(tap: .cgSessionEventTap)`) → `kTCCServicePostEvent`**, which WindowServer checks at
  post time (log: `WindowServer is checking access for accessor SebLolUtils … service=kTCCServicePostEvent`, 20:16:41).
  When the app has no PostEvent row of its own, tccd resolves PostEvent **through Accessibility**: after the user
  removed both rows with "–" (20:47:31 `Delete kTCCServiceAccessibility`, `Delete kTCCServicePostEvent`) and added
  only Accessibility back (20:47:37 `Modify kTCCServiceAccessibility`), the next launch read `PostEvent auth 2`
  (20:47:46). TalkToMe's tccd log shows the same: `Evaluated composed authorization from kTCCServicePostEvent to parent
  service kTCCServiceAccessibility` ([talktome #18][talktome]). System Settings shows both under one Accessibility
  switch, and one "–" deletes both.
- **Listen-only event tap → `kTCCServiceListenEvent` (Input Monitoring).** WindowServer checks it for our process
  (log: `WindowServer … ListenEvent`, re-checked right after every TCC write). Karabiner notes that on macOS 26
  Accessibility may also cover Input Monitoring ([Karabiner][karabiner]); we keep asking for Input Monitoring.
- **No service mismatch explains "never catches".** The old request `CGRequestPostEventAccess` produced a PostEvent
  prompt (`Notifying for access kTCCServicePostEvent`, 19:56:52); the user's switch wrote Accessibility (19:56:56);
  the next launch read PostEvent granted (19:59:44). It works, but it adds a separate PostEvent row that can go stale on
  its own. The new code asks with the Accessibility prompt (`AXIsProcessTrustedWithOptions`), like AltTab, Rectangle,
  Hammerspoon, Ice and Karabiner.

### 2. Which reads are live (the real root cause)
| Read | Live in the running process? | Evidence |
|---|---|---|
| `IOHIDCheckAccess(ListenEvent / PostEvent)` | **No.** First call per process asks tccd; later calls never do | Each launch shows exactly one ListenEvent and one PostEvent query from the app although the probe called two APIs per service. pid 80490 (the IOHIDCheckAccess build, polling every 1 s while waiting) sent **no** PostEvent/ListenEvent query in 65 s, through `Delete`/`Modify` writes at 20:46:46–20:47:37. The previous revision's claim "IOHIDCheckAccess = blocking IPC on every call" is wrong. |
| `CGPreflightPostEventAccess` / `CGPreflightListenEventAccess` | **No**, same per-process answer | Same log; Quinn (DTS): these don't change live, hence Settings' "Quit & Reopen" ([forum 758554][f758554]). |
| `AXIsProcessTrusted` | **Yes, mostly.** Its cache is dropped on `com.apple.accessibility.api`; the next call asks tccd | Two Accessibility queries ~0.1 s after every Settings write; it read the grant live at 20:47:38 (`auth 2`). It can latch a stale value if read between the notification and the write ([AltTab][alttab]). |
| Any read in a **fresh process** | **Yes** | Every new pid read the current state at once (19:56:18, 19:59:44, 20:47:46). Karabiner checks permissions exactly this way: it launches its core service with `permission-check` and reads the result file ([Karabiner][karabiner]). |
| Private `TCCAccessCheckAuditToken` / `TCCAccessPreflight` | Yes | AltTab ([source][alttab]). Private: not used. |

So the old verdict, decided by `IOHIDCheckAccess`, could never see a grant made while the app ran: each grant cost one
manual restart (19:56:05 grant → restart 19:56:18; 19:56:56 grant → restart 19:59:44; 20:47:37 grant → restart
20:47:46). Two permissions = two restarts, plus the stale entries below.

### 3. What mature apps do
- **Karabiner-Elements** (`permission_checker.hpp`): checks in a **fresh process** every 1 s until granted; prompts
  once (`std::call_once`); when the permissions arrive after having been missing
  (`restart_required_after_permissions_granted_`) it **terminates and is restarted**; on revocation it terminates too.
- **LinearMouse** (`AccessibilityPermission.swift`, `AccessibilityPermissionWindow.swift`): polls every 1 s on a
  background queue (AX && `IOHIDCheckAccess(PostEvent) == granted`); "a newly granted AX permission can precede event
  access in the current process. Permit one restart" (`AuthorizationProgress`, `completed` flag); restarts via a shell
  that waits for the pid to exit, then `open`. A watchdog creates a throwaway tap every 10 s and restarts on failure.
- **AltTab** (`SystemPermissions.swift`): re-checks on Darwin `com.apple.tcc.access.changed` (coalesced, 3 bounded
  retries), live private `TCCAccessCheckAuditToken`; shows the system prompt only while there is **no entry**, else
  opens the Settings pane (`promptOrOpenPane`).
- **Rectangle**: polls `AXIsProcessTrusted` every 0.3 s. **Ice**: polls every 1 s (`Timer.publish(every: 1)`).
  **Hammerspoon**: `com.apple.accessibility.api` + 0.15 s delay. These only need AX (AXUIElement), not posting or
  listening, which is why AX polling is enough for them.
- **MacPaw/PermissionsKit**: covers Calendar, Contacts, Photos, Full Disk Access only; nothing for Accessibility or
  Input Monitoring.
- **System Settings itself** offers "Quit & Reopen" after an Input Monitoring grant; TalkToMe saw it send a quit Apple
  event and relaunch the app ([talktome #18][talktome]).

### 4. Gotchas
- **Ad-hoc rebuilds (second cause).** TCC stores the designated requirement, for ad-hoc builds `cdhash H"…" or cdhash
  H"…"`. Every rebuild changes it. Log: `Failed to match existing code requirement for subject
  io.github.swojtyna.SebLolUtils and service kTCCServiceListenEvent / Accessibility / PostEvent` (stored `90b4…`,
  running `a6c5…` then `e28a…`) → `authValue=0 authReason=5`, while Settings still shows the row on. **Toggling does
  not refresh the stored requirement**: `Modify kTCCServiceAccessibility` at 20:34:13, 20:46:46, 20:47:08 each
  followed by the same mismatch. Only "–" and adding again fixed it (20:47:31/37). As of 20:48:46 the Input Monitoring
  row is still bound to the old build.
- **Responsible process.** Apps started with `open` are their own responsible process (no `responsible=` in their
  requests). Processes started directly from Terminal (`swift run`, MenuPreviews) are attributed to
  `responsible={com.apple.Terminal}`, so they test Terminal's grants, not the app's.
- **Prompts** appear only while the app has no entry in the list ([AltTab][alttab]); a stale or switched-off entry
  makes the request a no-op ([talktome #18][talktome]).
- **Timing.** tccd posts `com.apple.tcc.access.changed` ~30 ms after a write and never while idle ([AltTab][alttab]);
  Settings posts `com.apple.accessibility.api` before the write. A fresh-process read takes 10–20 ms here.
- **LSUIElement** changes nothing for TCC; the app is attributed by bundle (`BUNDLE_ATTRIBUTION … resolves to
  attributed bundle`). A child process started from the app's executable attributes to the same bundle.
- Revoking Accessibility while an active tap runs can freeze input ([forum 844416][f844416]); our tap is listen-only.
- Deep links `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility` / `?Privacy_ListenEvent`
  are still used by AltTab and LinearMouse ([list][urls]); macOS 27 renames the pane ([forum 858112][f858112]).

## What SebLolUtils does (ADR-028, replaces ADR-027)
- **Launch read:** `PermissionMonitor.track` reads each permission once in-process (`probeInProcess`). At launch this
  is current, and it is what the event tap and the key poster live with.
- **Live read:** `FreshProcessPermissionReader` runs the app's own executable with `--check-permissions` (handled in
  `main.swift` before any app code), parses one `PermissionProbe` line per permission, off the main thread, killed after
  3 s. Triggered by `com.apple.tcc.access.changed` (0.1 s), `com.apple.accessibility.api` (0.3 s), menu open, wake,
  and every 1 s while an enabled feature waits for a permission not granted anywhere. Concurrent requests coalesce.
- **Verdict (Core, `PermissionStatus(atLaunch:live:)`):** both granted → granted; live granted only → needs relaunch;
  live not granted → denied (revocation releases the feature). Accessibility = `AXIsProcessTrusted &&
  IOHIDCheckAccess(PostEvent) == granted` (LinearMouse); no entry while both say so.
- **Request on enable:** no entry → the system prompt (Accessibility prompt / `CGRequestListenEventAccess`); an entry
  exists → open the Settings pane (AltTab). Once per launch.
- **Automatic relaunch (Karabiner, LinearMouse):** when an enabled feature waits only for a grant that needs a
  relaunch, `AppController` quits through the normal path (every feature restores) and relaunches with
  `--relaunched-for-permissions <names>`. A copy started that way never relaunches for those permissions again (no
  loop); the menu then shows "⚠︎ Relaunch to finish …". The "Still not allowed? …" row is gone.
- **Diagnostics:** one line per permission with the launch answers, the live answers and the verdict.
- **Still the user's job:** an entry left from an older ad-hoc build reads denied in a fresh process too; only "–" and
  adding again fixes it. Lasting fix (not done, a decision for the user): sign every build with one self-signed "Code
  Signing" certificate, so the requirement pins to the certificate and bundle id ([nick-liu][nickliu]; DTS
  [forum 730043][f730043], [forum 795739][f795739]).

[alttab]: https://github.com/lwouis/alt-tab-macos/blob/master/src/macos/SystemPermissions.swift
[linearmouse]: https://github.com/linearmouse/linearmouse/blob/main/LinearMouse/AccessibilityPermission.swift
[karabiner]: https://github.com/pqrs-org/Karabiner-Elements/blob/main/src/apps/CoreService/include/core_service/agent/permission_checker.hpp
[rectangle]: https://github.com/rxhanson/Rectangle/blob/main/Rectangle/AccessibilityAuthorization/AccessibilityAuthorization.swift
[ice]: https://github.com/jordanbaird/Ice/blob/main/Ice/Permissions/Permission.swift
[hammerspoon]: https://github.com/Hammerspoon/hammerspoon/blob/master/Hammerspoon/MJAppDelegate.m
[permissionskit]: https://github.com/MacPaw/PermissionsKit
[talktome]: https://github.com/freibergergarcia/talktome/pull/18
[urls]: https://github.com/jaywcjlove/SystemSettings-URLs-macOS
[nickliu]: https://nick-liu.com/posts/tcc-cdhash-trap/
[f727984]: https://developer.apple.com/forums/thread/727984
[f652562]: https://developer.apple.com/forums/thread/652562
[f758554]: https://developer.apple.com/forums/thread/758554
[f744440]: https://developer.apple.com/forums/thread/744440
[f809431]: https://developer.apple.com/forums/thread/809431
[f122492]: https://developer.apple.com/forums/thread/122492
[f828052]: https://developer.apple.com/forums/thread/828052
[f844416]: https://developer.apple.com/forums/thread/844416
[f858112]: https://developer.apple.com/forums/thread/858112
[f858535]: https://developer.apple.com/forums/thread/858535
[f730043]: https://developer.apple.com/forums/thread/730043
[f795739]: https://developer.apple.com/forums/thread/795739
