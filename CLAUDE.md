# SebLolUtils: instructions for agents

macOS menu bar utility for League of Legends players. Every feature is a toggle, off by default, that restores system
state. Working notes live in `.ai/`: read `.ai/rules.md` (hard rules), `.ai/architecture.md` and `.ai/plan.md` before
changing code.

## Commands
```bash
scripts/check.sh        # swiftlint --fix, swiftlint --strict, swift build, swift test + 0.04 s per-test gate
scripts/bundle.sh       # build SebLolUtils.app into build/
```

Editing a .swift file triggers `scripts/lint-hook` (auto-fix + remaining violations reported back) when Claude Code
runs with this repo as the project. Otherwise run `scripts/check.sh` before every commit.
