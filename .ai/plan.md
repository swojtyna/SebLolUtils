# Plan

## Handoff (overwrite each session, ≤ 3 KB)
- 2026-12-10: v0.2.0 released + installed on the user's Mac (main 564d43a+). Signed with the stable self-signed
  identity "SebLolUtils Local Signing" (DR = identifier + certificate leaf), so TCC grants survive rebuilds; local
  builds use it via untracked `.signing-identity`. CI tag signing via secrets MACOS_SIGNING_P12_BASE64/_PASSWORD/
  _IDENTITY, sign by SHA-1 without trust step — UNVERIFIED on CI; check the `Show signature` step on the next tag.
- Permissions: fresh-process reads (`--check-permissions`) + one auto-relaunch after a grant (ADR-028); user confirmed
  it works after one remove/re-add.
- Game visibility fix: match counts as frontmost only with a visible GameClient window (polled 1 Hz).
- Riot hotfix 16.24.8469498 arrived 2026-12-10; unknown if it fixes the mouse (user to test with Raw Mouse off +
  in-game "Use software mouse").
- Open user tests in real matches: Cursor Lock effectiveness (debug CSV ON:
  ~/Library/Logs/io.github.swojtyna.SebLolUtils/cursor-lock.csv), ⌘Tab/minimize release, Restore League Cursor
  (no false A presses). Hot Corners untested (user has none).
- Later: Developer ID when the user buys an Apple account (users re-grant once); real screenshots for README
  (needs Screen Recording for the terminal).

## Milestones
| # | Scope | Owner | Status |
|---|---|---|---|
| M0 | Research (menu UX, tech, raw-mouse design, practices, HID write spike), architecture, rules | architect | done |
| M1 | Package.swift (3 targets + 2 test targets), all Ports protocols + model types in Core, fakes, scripts (check, test-gate, bundle), CI workflow, empty MenuBarExtra app that builds into .app | agent | done |
| M2 | Core: RawMouseController + recovery + conflict detector + restoreValue + game-state derivation + MenuModel; >= 36 controller tests + tables | agent | done |
| M3 | System adapters (IOHID, Workspace game monitor, system events, JSON store, settings, login item, timer, clock, logger) | agent (parallel with M2 after M1) | done |
| M4 | App: composition root, MenuBarExtra rendering MenuModel, icon states, signals, About | agent | done |
| R1 | Review round: 3 reviewers (correctness / safety+restore / tests+architecture, one sceptic) + 1 "how others do it"; fixes | agents | done |
| M6 | v0.2 refactor to FeatureHost (multi-feature.md §6 steps), menu bar icons | agent | done |
| M7 | Cursor Lock (edge guard, lock area menu, Input Monitoring flow) | agent (worktree) | done |
| M8 | Hot Corners, Shake to Locate, System Shortcuts | agents (worktrees) | done |
| R2 | Review round (3 + compare) and fixes; user tests spikes in Practice Tool | agents + user | done |
| M9 | README/previews update, v0.2.0 | architect | done |
| M5 | Manual verification on this Mac, README with screenshots, v0.1.0 release zip | architect | done |

## Backlog from prior-art review (2026-12-09, .ai/research/prior-art-*.md)
- Cursor Lock (M7): before each warp set local events suppression interval to 0 (CGEventSource combinedSessionState)
  so input doesn't freeze ~250 ms; include otherMouseDragged in the event mask; area = game window with last-known
  bounds fallback (never NSScreen.main); no CGWindowList calls inside the tap callback; optional debug CSV log.
  Ref: mxrlkn/mouselock PR #27 (measured ~8 ms leak in listen-only mode).
- Single-instance guard (second launch activates/quits). Ref: dohooo/better-league.
- Re-check permissions while a feature runs; stop + warn if revoked.
- Diagnostics/conflict hints: detect LinearMouse, Karabiner, BetterTouchTool, lot, cataclysm (read-only).
- Idea (needs spike + user OK): "Cmd acts as Alt in game" via hidutil UserKeyMapping, preserving user mappings.
- Rejected (synthetic input, rule 2): trackpad tap→right click (lot_macOS), cursor redraw via fake key (better-league),
  Karabiner remaps.

## Open questions for the user (collect, don't block)
- DECIDED 2026-12-09 (user): stay unsigned/ad-hoc (no Developer ID); policy = while frontmost.
