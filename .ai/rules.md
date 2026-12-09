# Hard rules

1. **One unit test takes at most 0.04 s** (setup + test + teardown). No real processes, HID writes, sleeps, network or
   filesystem beyond a temp dir. System access goes through protocols with fakes; time through an injected clock.
   CI fails any test above 0.04 s.
2. **Never touch the game**: no reading/writing its memory or files, no synthetic input, no injection. The game ships Riot
   Vanguard. Only macOS settings the user could change themselves, always restored.
3. **Every feature is a toggle, off by default**, and restores system state when turned off, when the game ends, when the
   app quits, and after a crash (persisted "original value" + restore on next launch).
4. **General, not tailored to one Mac**: no hard-coded paths, users, devices or vendor IDs.
5. Work lands on `main` on GitHub (push). Commit messages in English, imperative.
