# Plan

## Handoff (overwrite each session, ≤ 3 KB)
- 2026-12-09: v0.1.0 released (https://github.com/swojtyna/SebLolUtils/releases/tag/v0.1.0), built locally from the
  tag because the `xcode-27` hosted runner was not acquired twice (tag CI run 48334802247 cancelled). main CI green.
- 163 tests ≤ 0.04 s; R1 review + verification pass done (.ai/reviews/R1.md, ADR-006..013).
- Not yet done: real screenshots (needs Screen Recording permission for the terminal), feature tested in a real match
  by the user, decided: unsigned, frontmost.
- Next ideas: linear-scaling mode + speed slider (later), cursor lock, lag diagnostics (from lol-fun-test tools).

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

## Open questions for the user (collect, don't block)
- DECIDED 2026-12-09 (user): stay unsigned/ad-hoc (no Developer ID); policy = while frontmost.
