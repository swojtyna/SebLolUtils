# Plan

## Handoff (overwrite each session, ≤ 3 KB)
- 2026-12-09 evening: main 33110e5 has M6 (FeatureHost) + Hot Corners + Shake to Locate + System Shortcuts, 331 tests.
- Cursor Lock (M7) paused at user's request (gaming): worktree ../SebLolUtils-lock, branch m7-cursor-lock, commit
  655d9f4 (core: edge-guard controller, lock area, menu text) + 1 uncommitted file; next: System adapters (listen-only
  tap, window bounds, Input Monitoring flow), assembly, rebase onto main (register in AppModel.makeFeatures).
- Then: R2 review round, user Practice Tool tests (Dock restart in fullscreen, shortcuts, shake, cursor lock), v0.2.0.
- Note: commit 79414ba on main doesn't build (merge glitch, fixed in 42a83fa). Use `set -o pipefail`/check exit code.
- Flaky timing seen once: AccelerationConversionTests.readsNumber 0.0437 s — investigate in R2.
- v0.1 testing: app holds -1 correctly in game (541/541 samples); slight slide on HUD/shop remains (likely game's
  two cursor paths; Riot posted a critical macOS "Gameplay Issues" incident at 16:30 UTC).

## Milestones
| # | Scope | Owner | Status |
|---|---|---|---|
| M0 | Research (menu UX, tech, raw-mouse design, practices, HID write spike), architecture, rules | architect | done |
| M1 | Package.swift (3 targets + 2 test targets), all Ports protocols + model types in Core, fakes, scripts (check, test-gate, bundle), CI workflow, empty MenuBarExtra app that builds into .app | agent | done |
| M2 | Core: RawMouseController + recovery + conflict detector + restoreValue + game-state derivation + MenuModel; >= 36 controller tests + tables | agent | done |
| M3 | System adapters (IOHID, Workspace game monitor, system events, JSON store, settings, login item, timer, clock, logger) | agent (parallel with M2 after M1) | done |
| M4 | App: composition root, MenuBarExtra rendering MenuModel, icon states, signals, About | agent | done |
| R1 | Review round: 3 reviewers (correctness / safety+restore / tests+architecture, one sceptic) + 1 "how others do it"; fixes | agents | done |
| M6 | v0.2 refactor to FeatureHost (multi-feature.md §6 steps), menu bar icons | agent | todo |
| M7 | Cursor Lock (edge guard, lock area menu, Input Monitoring flow) | agent (worktree) | todo |
| M8 | Hot Corners, Shake to Locate, System Shortcuts | agents (worktrees) | todo |
| R2 | Review round (3 + compare) and fixes; user tests spikes in Practice Tool | agents + user | todo |
| M9 | README/previews update, v0.2.0 | architect | todo |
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
