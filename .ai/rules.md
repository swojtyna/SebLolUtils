# Hard rules

1. **One unit test takes at most 0.04 s** (setup + test + teardown). No real processes, HID writes, sleeps, network or
   filesystem beyond a temp dir. System access goes through protocols with fakes; time through an injected clock.
   CI fails any test above 0.04 s.
2. **Never touch the game**: no reading/writing its memory or files, no synthetic input, no injection. The game ships Riot
   Vanguard. Only macOS settings the user could change themselves, always restored.
   Single documented exception: Cursor Restore (ADR-022), opt-in, off by default, with a risk note.
3. **Every feature is a toggle, off by default**, and restores system state when turned off, when the game ends, when the
   app quits, and after a crash (persisted "original value" + restore on next launch).
4. **General, not tailored to one Mac**: no hard-coded paths, users, devices or vendor IDs.
5. Work lands on `main` on GitHub (push). Commit messages in English, imperative.
6. **Lint:** SwiftLint with `.swiftlint.yml`. Auto-fix first (`swiftlint --fix`), then `swiftlint lint --strict` must be
   clean. `scripts/check.sh` runs both; CI runs it too. Custom rules forbid sleeps in tests and system calls in the core.
7. **Commits:** explicit paths in `git add` (never `-A` blind), English imperative messages, `scripts/check.sh` green
   before commit. Small commits, one concern each.
8. **Agents:** report back in ≤ ~1500 characters (result, decision, `path:line` for details). Full outputs go to the
   scratchpad, not into the report.
9. **Reviews:** after each milestone 3 reviewers with different focus (correctness; safety: game untouched, TCC, restore
   paths; tests + architecture) and 1 agent comparing with how other apps do it. One reviewer is told to be a skeptic.
   Findings and what was done about them go to `.ai/reviews/<milestone>.md`.
10. **Decisions:** anything that changes `.ai/architecture.md` gets an ADR entry at its end (date, decision, why).
