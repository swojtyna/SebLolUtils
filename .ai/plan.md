# Plan

## Handoff (overwrite each session, ≤ 3 KB)
- 2026-12-09: M0 done (research + architecture). Next: M1 skeleton. User away; architect delegates per milestone.

## Milestones
| # | Scope | Owner | Status |
|---|---|---|---|
| M0 | Research (menu UX, tech, raw-mouse design, practices, HID write spike), architecture, rules | architect | done |
| M1 | Package.swift (3 targets + 2 test targets), all Ports protocols + model types in Core, fakes, scripts (check, test-gate, bundle), CI workflow, empty MenuBarExtra app that builds into .app | agent | todo |
| M2 | Core: RawMouseController + recovery + conflict detector + restoreValue + game-state derivation + MenuModel; >= 36 controller tests + tables | agent | todo |
| M3 | System adapters (IOHID, Workspace game monitor, system events, JSON store, settings, login item, timer, clock, logger) | agent (parallel with M2 after M1) | todo |
| M4 | App: composition root, MenuBarExtra rendering MenuModel, icon states, signals, About | agent | todo |
| R1 | Review round: 3 reviewers (correctness / safety+restore / tests+architecture, one sceptic) + 1 "how others do it"; fixes | agents | todo |
| M5 | Manual verification on this Mac, README with screenshots, v0.1.0 release zip | architect | todo |

## Open questions for the user (collect, don't block)
- Developer ID (USD 99/yr) for smooth install, or stay ad-hoc?
- Policy default: frontmost (recommended) vs while running.
