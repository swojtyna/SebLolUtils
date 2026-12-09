# Plan

## Handoff (overwrite each session, ≤ 3 KB)
- 2026-12-09: M0, M1, M3 merged to main, CI green (runner xcode-27, SwiftLint pinned 0.63.1). M2 on branch m2-core (73 tests). Integration + M4 in progress on branch m4-app (worktree ../SebLolUtils-m4). Next: R1 review round, then M5 README/screenshots/release. User away.

## Milestones
| # | Scope | Owner | Status |
|---|---|---|---|
| M0 | Research (menu UX, tech, raw-mouse design, practices, HID write spike), architecture, rules | architect | done |
| M1 | Package.swift (3 targets + 2 test targets), all Ports protocols + model types in Core, fakes, scripts (check, test-gate, bundle), CI workflow, empty MenuBarExtra app that builds into .app | agent | done |
| M2 | Core: RawMouseController + recovery + conflict detector + restoreValue + game-state derivation + MenuModel; >= 36 controller tests + tables | agent | done (branch), merging |
| M3 | System adapters (IOHID, Workspace game monitor, system events, JSON store, settings, login item, timer, clock, logger) | agent (parallel with M2 after M1) | done |
| M4 | App: composition root, MenuBarExtra rendering MenuModel, icon states, signals, About | agent | in progress |
| R1 | Review round: 3 reviewers (correctness / safety+restore / tests+architecture, one sceptic) + 1 "how others do it"; fixes | agents | todo |
| M5 | Manual verification on this Mac, README with screenshots, v0.1.0 release zip | architect | todo |

## Open questions for the user (collect, don't block)
- Developer ID (USD 99/yr) for smooth install, or stay ad-hoc?
- Policy default: frontmost (recommended) vs while running.
