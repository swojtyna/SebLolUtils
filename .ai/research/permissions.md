# Permission detection (TCC): live reads, stale entries (2026-12-09)

Problem: on a real Mac (macOS 26.7, ad-hoc signed build reinstalled several times), System Settings showed SebLolUtils ON
under Accessibility, but the menu still said "Waiting for Accessibility permission". Same risk for Input Monitoring.

## Findings

Apple Developer Forums block automated fetching, so forum claims below come from search excerpts ("reported"). The
strongest evidence is current AltTab and LinearMouse source.

### Which reads are live

| API | Live? | Notes |
|---|---|---|
| `AXIsProcessTrusted()` / `…WithOptions(prompt: false)` | **No**: a per-process cache, refreshed when the distributed notification `com.apple.accessibility.api` arrives | Settings posts that notification *before* tccd stores the change, so the refresh can read the old value and keep it until the next post. Wrong values after fast toggles (macOS 13+). Removing the app with "–" posts nothing, so it stays true. [AltTab][alttab], [forum 727984][f727984], [forum 652562][f652562] |
| `CGPreflightPostEventAccess()` | **No**: cached for the life of the process | Quinn (DTS): these values don't change live, which is why Settings offers "Quit & Reopen". Can read false while AX reads true. [forum 758554][f758554] |
| `CGPreflightListenEventAccess()` | **No**: same family, keeps stale grants | [LinearMouse][linearmouse] comment: "AX and CG preflight can retain stale grants after a permission is revoked." |
| `IOHIDCheckAccess(kIOHIDRequestTypeListenEvent / PostEvent)` | **Yes**: blocking IPC to tccd on every call | Reports removal of the entry as `unknown`. LinearMouse treats Accessibility as enabled only when `AXIsProcessTrusted && IOHIDCheckAccess(PostEvent) == granted`. One forum report says ListenEvent always read denied ([forum 809431][f809431]); not reproduced elsewhere. |
| Private `TCCAccessCheckAuditToken` / `TCCAccessPreflight` | Yes | AltTab uses them (private API: we don't). |

### Change notifications
- `com.apple.accessibility.api` (distributed): posted when the Accessibility list changes, sometimes before the store.
  Re-read after a short delay and keep polling. A menu bar app is almost always inactive, and NSApplication suspends
  distributed notifications for inactive apps, so observe with `suspensionBehavior: .deliverImmediately`.
- `com.apple.tcc.access.changed` (Darwin, `notify_register_dispatch`): tccd posts it about 30 ms after every write, for
  any app or service, and never while idle. AltTab relies on it ([AltTab][alttab]). The name is undocumented, so it is
  only a hint.

### Event taps
- A listen-only tap needs Input Monitoring; an active (filtering) tap needs Accessibility, which also covers listening
  ([forum 122492][f122492], [forum 828052][f828052]).
- `CGEventTapCreate` returns NULL without permission. Nothing suggests a NULL tap starts working later, so create it
  again after the grant. Quinn: retrying tap creation is the most reliable trust probe and works without a relaunch
  (said about Accessibility) ([forum 758554][f758554], [forum 744440][f744440]).
- Revoking Accessibility while an active tap runs can freeze input ([forum 844416][f844416]). Our tap is listen-only.

### How other apps do it
- **Rectangle:** polls `AXIsProcessTrusted` every 0.3 s while its permission window is open ([source][rectangle]).
- **LinearMouse:** polls every 1 s on a background queue. Requires the live `IOHIDCheckAccess`, and relaunches itself
  once when AX turns trusted, because "a newly granted AX permission can precede event access in the current process"
  ([source][linearmouse]).
- **AltTab:** driven by `com.apple.tcc.access.changed` plus a private fresh check, with three bounded retries. Shows the
  system prompt only while there is no entry; otherwise it opens the Settings pane ([source][alttab]).
- Hammerspoon, Ice, Raycast, BetterTouchTool and Karabiner: not inspected (GitHub rate limit).
- **Deep links:** `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility` (and
  `?Privacy_ListenEvent`) are still used by current AltTab and LinearMouse. The newer form is
  `com.apple.settings.PrivacySecurity.extension?<anchor>` ([list][urls]). Some old anchors only open the top-level
  pane on 27.x ([forum 858112][f858112]). `Privacy_ListenEvent` on 26 is unverified.

### Stale entry: Settings shows ON, macOS says no
- TCC stores a code requirement (csreq) with the grant. For an ad-hoc binary the designated requirement is only
  `cdhash H"…"`. Our installed app currently reads `designated => cdhash H"a6c5…" or cdhash H"0101…"`. Every rebuild
  changes the cdhash, so the old row stays visible and switched on while access is denied. Toggling off and on often
  does nothing. Removing the app with "–" and adding it again works until the next rebuild ([nick-liu][nickliu];
  DTS [forum 730043][f730043], [forum 795739][f795739]).
- The live check reports `denied` in that state (`unknown` once the row is removed). Settings shows ON, but the
  public API can't tell us that. So we infer a stale entry from the user's actions: still denied N seconds after the
  user went to Settings for it.
- **Lasting fix (not done here, a decision for the user):** sign every build with one self-signed "Code Signing"
  certificate from the Keychain. The requirement then pins to the certificate and bundle id and survives rebuilds
  (check with `codesign -d -r-`). An ad-hoc signature with an explicit `-r 'designated => identifier "…"'` might also
  work, but this is unverified.

## What SebLolUtils does (ADR-027)
- `TCCPermissionService.probe` reads everything: Accessibility = `IOHIDCheckAccess(PostEvent)`, `AXIsProcessTrusted`
  and `CGPreflightPostEventAccess`; Input Monitoring = `IOHIDCheckAccess(ListenEvent)` and
  `CGPreflightListenEventAccess`. It never prompts.
- Core (`PermissionStatus`) decides:
  - The live check says denied: **denied**.
  - It says granted and the cached preflight agrees: **granted**.
  - Accessibility only: the live check grants but `CGPreflightPostEventAccess` is still false: **needs relaunch**. The
    key poster checks that same cached preflight before posting, so a relaunch is genuinely required. Input Monitoring
    never needs a relaunch: the tap is created only after the live grant.
  - No entry: fall back to the cached reads.
- `PermissionMonitor` re-reads on `AccessibilityChangeSignal` (0.3 s after `com.apple.accessibility.api`) and on
  `TCCChangeSignal` (0.1 s after `com.apple.tcc.access.changed`), on menu open and wake, and every 1 s while an enabled
  feature waits or an active one uses the permission.
- Still denied 10 s after Allow… or the system prompt: under the Allow row the menu shows "Still not allowed? Remove
  SebLolUtils in Settings (–) and add it again", which opens the same deep link. Going to Settings again restarts the
  delay.
- Cursor Lock creates its tap only while Input Monitoring reads granted, stops it on revocation, and creates a fresh one
  after a new grant. A refused tap is retried on every poll (Try Again row).
- Copy Diagnostic Info starts with one line per permission: every raw answer, the verdict, and how long ago Settings
  was opened.

[alttab]: https://github.com/lwouis/alt-tab-macos/blob/master/src/macos/SystemPermissions.swift
[linearmouse]: https://github.com/linearmouse/linearmouse/blob/main/LinearMouse/AccessibilityPermission.swift
[rectangle]: https://github.com/rxhanson/Rectangle/blob/main/Rectangle/AccessibilityAuthorization/AccessibilityAuthorization.swift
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
[f730043]: https://developer.apple.com/forums/thread/730043
[f795739]: https://developer.apple.com/forums/thread/795739
