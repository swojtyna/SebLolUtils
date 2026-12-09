# Practices worth reusing from sibling repos

Sources (all read on 2026-12-09):
- **T** = `../ios-game-template-app` (Swift iOS template). Its `.claude/rules/bundy-*.md` are only routers
  ("read `.bundy/guides/<x>/GUIDE.md` before editing"); `.bundy` is a symlink to `../bundy-spritekit/bundy` and the
  guides **do exist** there. Paths below starting `G/` mean `../ios-game-template-app/.bundy/guides/`. The guides
  are in Polish; SebLolUtils has no `.bundy`, so anything adopted must be inlined in English.
- **R** = `../ios-game-researches` (Python research pipeline).
- **Experiment**: the 0.04 s gate below was built and run in a throwaway SwiftPM package (Swift 6.4, macOS 26).
  Both variants caught a 60 ms test and passed 0.1 ms tests.

Current gaps in SebLolUtils: `CLAUDE.md` names `scripts/check.sh`, `scripts/bundle.sh` and `.ai/architecture.md`,
but none of them exist yet. `.swiftlint.yml` already holds `make_sut_returns_tested_object`, `no_sleep_in_tests`,
`no_process_in_core` and `no_print`.

Verdicts: **adopt** = copy as is, **adapt** = keep the idea and change the shape, **skip** = not worth it here.

---

## 1. Unit-test conventions

### 1.1 Swift Testing only, never mixed with XCTest — **adopt**
What: `@Suite("Readable name")` on a `struct`, `@Test("Sentence")` in English, function name without the `test`
prefix. `#expect` by default, `try #require` for unwrapping (never `!`). Never mix `#expect` and `XCTAssert` in one
function, because the second framework's assertion is not reported (G/unit-tests/GUIDE.md:36-37, 79-84).
Why: Swift Testing gives parameterised tests, `confirmation`, `withKnownIssue` and xUnit output with per-test
times, which the time gate needs (1.4).
How: put this in `.claude/rules/swift-tests.md` (1.6).

### 1.2 `makeSUT` returns only the object under test — **adopt** (lint rule already copied)
What: `makeSUT(...)` builds a fresh SUT per test with dependencies passed through `init`. The test creates the spy
or fake itself and passes it in. Never return SUT and spy together in a tuple or a `struct SUT`
(G/unit-tests/GUIDE.md:85-94). Helpers live in `private extension XTests` under `// MARK: - Helpers`
(G/unit-tests/references/patterns.md:43-56). Shared starting state goes in a named step function such as
`startJump(of:)`, not in a `makeSUT` variant.
```swift
@Suite("Toggle — restore on quit")
struct FeatureToggleTests {

    @Test("Turning the toggle off restores the original value")
    func turningOffRestoresOriginal() throws {
        let settings = SystemSettingSpy(current: 5)
        let sut = makeSUT(settings: settings)

        sut.turnOn()
        sut.turnOff()

        #expect(settings.writes == [0, 5])
    }
}

// MARK: - Helpers

private extension FeatureToggleTests {

    func makeSUT(settings: SystemSettingSpy) -> FeatureToggle {
        FeatureToggle(setting: settings, store: OriginalValueStoreMock())
    }
}
```

### 1.3 Test doubles: naming and location — **adapt**
What: T uses the suffix `…Spy` for a double that records calls (`calls: [Call]` with an `enum Call: Equatable`,
`private(set)`) and `…Mock` for a double that returns or holds set values. Doubles are minimal, implement only what
the test uses, and live in `Tests/<Target>Tests/Mocks/`. A new helper is written only when a second test would copy
it (patterns.md:128-133, GUIDE.md:149; example
`../ios-game-template-app/ios-game-template-app/ios-game-template-appTests/Flow/Mocks/GameFlowPresentingSpy.swift:1-45`).
Adapt: `.ai/rules.md:4` already says "fakes", so add a third suffix, `…Fake`, for a working in-memory implementation
(`ClockFake`, `UserDefaults` replacement). Keep the suffix form; T's old prefix form `SpyComponent` is explicitly
not to be copied (patterns.md:132-133). For `UserDefaults`, a test uses `UserDefaults(suiteName: UUID().uuidString)`
and never `.standard` (patterns.md:134-135).

### 1.4 Per-test 0.04 s gate for `swift test` — **adopt (new; T has no gate, R has one for pytest)**
What R does: `tests/conftest.py:41-110` times setup, call and teardown in CPU seconds (so a busy Mac does not make a
test flaky) and fails a slow test with a message that says how to fix it. It also fails a test that leaves a child
process running (`:97-101`) and makes `time.sleep` raise (`:113-126`). Old offenders are listed in
`tests/slow_tests_debt.txt`, a list that only shrinks; the env var may only lower the limit (`:42`).
Swift has no per-test CPU accounting, so use wall clock in two layers.

**Layer A, the backstop (cannot be forgotten): xUnit report plus a script.**
`swift test --xunit-output build/tests.xml` writes `build/tests-swift-testing.xml`, with one `<testcase time=…>` per
`@Test` function. A parameterised test is one row whose time is the sum of its cases, which is stricter, and that is
fine. Create `scripts/test-time-gate` (python3, stdlib only; verified):
```python
#!/usr/bin/env python3
"""Fail if any test in the xUnit report(s) took more than 0.04 s. Usage: test-time-gate <report.xml>... [--debt FILE]"""
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

LIMIT_S = 0.04
args = sys.argv[1:]
debt_file = Path(args.pop(args.index("--debt") + 1)) if "--debt" in args else None
if "--debt" in args:
    args.remove("--debt")
debt = set()
if debt_file and debt_file.exists():
    debt = {l.strip() for l in debt_file.read_text().splitlines() if l.strip() and not l.startswith("#")}

slow, seen = [], 0
for report in args:
    for case in ET.parse(report).iter("testcase"):
        seen += 1
        name = f'{case.get("classname")}/{case.get("name")}'
        spent = float(case.get("time", "0"))
        if spent > LIMIT_S and name not in debt:
            slow.append((spent, name))
if seen == 0:
    sys.exit("test-time-gate: no <testcase> in the reports - did swift test write --xunit-output?")
for spent, name in sorted(slow, reverse=True):
    print(f"SLOW {spent:.3f} s  {name}", file=sys.stderr)
if slow:
    sys.exit(f"test-time-gate: {len(slow)} test(s) over {LIMIT_S} s. Fix: pure logic on small data, fake behind "
             "the system protocol, injected clock. Never add to the debt list.")
print(f"test-time-gate: {seen} tests, all <= {LIMIT_S} s")
```
Plus `Tests/slow_tests_debt.txt`, which starts with only a comment header: "remove a line once fast; never add one".
In a new repo it should stay empty forever.

**Layer B, fast feedback per test case (also in Xcode): a Swift Testing scoping trait** (Swift ≥ 6.1; verified).
Put it in a shared test-support file, for example `Tests/SebLolUtilsCoreTests/Support/PerTestTimeLimit.swift`:
```swift
import Testing

/// Fails any test case whose body (with makeSUT and fakes) takes longer than 0.04 s of wall-clock time.
struct PerTestTimeLimit: SuiteTrait, TestTrait, TestScoping {

    static let limit: Duration = .milliseconds(40)

    var isRecursive: Bool { true }

    func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable () async throws -> Void,
    ) async throws {
        guard testCase != nil else {
            return try await function()
        }
        let start = ContinuousClock.now
        try await function()
        let spent = ContinuousClock.now - start
        if spent > Self.limit {
            Issue.record("\(test.name) took \(spent); one test may take at most \(Self.limit). Inject a clock or a fake.")
        }
    }
}

extension Trait where Self == PerTestTimeLimit {

    static var perTestTimeLimit: Self { Self() }
}
```
Use it as `@Suite("…", .perTestTimeLimit)`. To make it mandatory, add a SwiftLint rule (regex
`@Suite\((?![^)]*perTestTimeLimit)`, included `Tests/`, severity error). The trait does not time the suite's `init`,
which Layer A does, so keep both. Each test target needs its own copy of the trait, or a `SebLolUtilsTesting` target
once there is a second test target (the T pattern for `GameCoreTesting`, G/unit-tests/GUIDE.md:103-124).

Flakiness: R measures CPU so a busy Mac does not fail a fast test (`conftest.py:89-91`). In Swift, if wall-clock
noise shows up, run the gate pass with `swift test --no-parallel` (verified: it works with `--xunit-output` and costs
little on a pure-logic suite). Lesson from the game repo (`../ios-game-brick-volley/.bundy-local/loop/rl98/report.md:5`):
the first test in a process paid a one-off framework cost (the first `SKView` took 33–41 ms), so a per-test limit
fails whichever test happens to run first. SebLolUtils avoids this by keeping AppKit, IOKit and SwiftUI out of the
test targets (Core is pure, `.swiftlint.yml` `no_process_in_core`). Do not add a "warm-up" test as a workaround.

### 1.5 Other test rules from T — **adopt**
- Parameterise variants with `@Test(arguments:)` instead of copying the test. `arguments: a, b` is a cartesian product
  (use it for transition tables), `zip(a, b)` gives pairs. The argument type must be visible to the test, so declare
  the enum in the suite body, not in a `private extension` (references/swift-testing.md:15-23).
- `confirmation(expectedCount:)` for callbacks instead of flags and sleeps (swift-testing.md:27-37).
- `withKnownIssue` instead of `.disabled` for a known bug (GUIDE.md:55-57).
- `.serialized` only for suites that touch shared state. Better still, have none (GUIDE.md:49-50).
- Inject randomness and time; never read `Date()` or a global clock in tested code (patterns.md:63-75). For
  SebLolUtils, inject a `any Clock<Duration>` or a small `now: () -> Date` closure.
- **Mutation check**: break the guarded code for a moment (invert a condition, drop a call), see the test go red with
  a message that points at the broken behaviour, then restore it. A test that survives the mutation guards nothing
  (GUIDE.md:19-22).
- Do not create a test file just so every type "has a test". Code with no decisions in it (forwarding, getters) is
  covered by the test of the layer that uses it (GUIDE.md:53-54, 74-75).
- Test layout mirrors `Sources/`; doubles go in `Mocks/` (GUIDE.md:7-12).

### 1.6 Path-scoped rule file — **adopt**
What: `.claude/rules/*.md` files with `paths:` front matter load automatically when a matching file is read
(T `.claude/rules/bundy-unit-tests.md:1-7`). R caps each file at about 1.5k tokens and does not use them for CLI
work, because they would not load (R `docs/adr/0066-fixed-context-budget.md:24`).
How: create `.claude/rules/swift-tests.md` with the content of 1.1–1.5 inlined, not as a pointer to a guide:
```markdown
---
paths:
  - "Tests/**/*.swift"
---
# Unit tests (Swift Testing)
- @Suite("…", .perTestTimeLimit) struct; @Test("English sentence"); no `test` prefix; #expect / try #require, never `!`.
- makeSUT(...) returns only the SUT; the test creates Spy/Mock/Fake and passes it in (lint enforces).
- Doubles in Tests/<Target>Tests/Mocks/: …Spy records calls (enum Call), …Mock returns set values, …Fake works in memory.
- No sleep, no real Process/IOKit/NSWorkspace/UserDefaults.standard; inject clock and system protocols.
- Variants via @Test(arguments:); state machines: full transition table (cartesian arguments).
- Mutation-check every new test. Known bug → withKnownIssue, never .disabled.
- ≤ 0.04 s per test: scripts/check.sh fails slower ones (scripts/test-time-gate); Tests/slow_tests_debt.txt never grows.
```
Add `.claude/rules/swift-style.md` (`paths: ["**/*.swift"]`) with section 3 the same way.

---

## 2. DI and state machines for a small Swift 6 app

### 2.1 Init injection, protocol named by role, composition root — **adapt**
What T does: a `DIContainer` isolated to `MainActor` with `.unique` and `.application` scopes, `@Injected` and
`@LazyInjected` wrappers for view controllers, `resolve` only inside `<Module>Injection.register(in:)`, and
registration always under a protocol (G/dependency-injection/GUIDE.md:5-54;
`../ios-game-template-app/Packages/Common/GameCore/Sources/GameCore/DIContainer/DIContainer.swift:1-76`). The rules
worth keeping (GUIDE.md:65-88): never pass a container through `init`; never hide `.shared` or `resolve` inside a
method body; do not catch a missing dependency; break a cycle by splitting the type, not by making it lazy.
Why adapt: a menu bar app with about 5–10 services gets no benefit from a container or property wrappers. Hand-wired
"pure DI" at one composition root gives the same testability with no runtime `fatalError` path.
How:
- `Sources/SebLolUtils/App/AppComposition.swift` (the only file that writes `…Impl(...)` for system services) builds
  the graph once in the `@main` App or `AppDelegate`. Everything else takes dependencies through `init`.
- Protocol named by its role (`DisplaySettingWriting`, `GameProcessObserving`); the system implementation is the same
  name plus `Impl` (G/swift-style/GUIDE.md:55-63). A type without a protocol gets no `Impl` suffix.
- Protocols live in Core; `…Impl` lives in the System module (this matches `no_process_in_core`).
- Optional lint rule, a copy of T's `container_outside_registration`, aimed at singletons:
  regex `\b(\w+Impl)\(` with `excluded: '(App/AppComposition\.swift|Tests/)'`, so an Impl is only built at the root.

### 2.2 State machine: one place for transitions, callers just send events — **adapt**
What T does: GameplayKit `GKState` subclasses where transition rules live only in `canTransition(to:)`. Effects go in
`onEnter`, cleanup in `onExit`. Input writes an "intent"; the state reads it. **Never check the current state outside
the machine to decide on a transition** (`if state is Idle { enter(Jump) }`): call `enter` and let the machine refuse
(G/state-machine/GUIDE.md:5-39, G/game-flow/GUIDE.md:46-47). Expose a counter that only grows for UI and tests instead
of a state that lasts a split second (state-machine/GUIDE.md:38-39). Test every pair of states with a table
(patterns.md:77-93).
Why adapt: GameplayKit and its Swift 6 isolation bridge (G/swift6-spritekit/GUIDE.md:55-70) are overkill here. A
value-type reducer is pure, `Sendable`, and takes microseconds to test.
How (for example `Sources/SebLolUtilsCore/Toggle/ToggleState.swift`):
```swift
enum ToggleState: Equatable, Sendable, CaseIterable { case off, on, restoring }
enum ToggleEvent: Equatable, Sendable, CaseIterable { case userEnabled, userDisabled, gameEnded, appQuit, restored }
enum ToggleEffect: Equatable, Sendable { case saveOriginalAndApply, restoreOriginal }

/// The only place that knows which transitions exist. Unknown event in a state = no change, no effect.
func reduce(_ state: ToggleState, _ event: ToggleEvent) -> (ToggleState, [ToggleEffect]) {
    switch (state, event) {
    case (.off, .userEnabled): (.on, [.saveOriginalAndApply])
    case (.on, .userDisabled), (.on, .gameEnded), (.on, .appQuit): (.restoring, [.restoreOriginal])
    case (.restoring, .restored): (.off, [])
    default: (state, [])
    }
}
```
A thin `@MainActor` controller holds the state, calls `reduce` and runs the effects through injected protocols.
The UI only calls `controller.send(.userEnabled)`. The test is a full table of `ToggleState.allCases × ToggleEvent.allCases`
compared against a `Constants.allowed` dictionary, so a transition that disappears and one that appears both turn the
same test red. Crash recovery (`.ai/rules.md:8-9`) is a launch event (`.launchedWithSavedOriginal`) in the same table.

### 2.3 Swift 6 settings — **adopt**
What T uses: `.defaultIsolation(MainActor.self)` on every target including tests
(`../ios-game-template-app/Packages/Common/GameCore/Package.swift:14-32`), `MemberImportVisibility`, approachable
concurrency (`project.yml:28-49`). Do not "fix" isolation errors with `@preconcurrency` or by switching to Swift 5
without asking the user (swift6-spritekit/GUIDE.md:50-53).
How in `Package.swift`: put `swiftSettings: [.defaultIsolation(MainActor.self), .enableUpcomingFeature("MemberImportVisibility")]`
on the app and its tests. For Core, consider leaving default (nonisolated) isolation with `Sendable` value types, so
the reducer can be used from any context. Record that choice as an ADR.

### 2.4 Logger — **adapt** (T has no logger code, only the `no_print` lint rule)
How: one `Logger(subsystem: Bundle.main.bundleIdentifier ?? "SebLolUtils", category: "<Feature>")` per type, as a
`private static let`, in the App and System modules only. Core returns values and stays free of logging. Use
`privacy: .public` only for non-personal values such as setting names. Never log device serials or user paths, which
also serves `.ai/rules.md:10`.

---

## 3. Style rules (for `.claude/rules/swift-style.md` or `.ai/rules.md`) — **adopt** unless noted
Source: G/swift-style/GUIDE.md.
- File layout: `// MARK: - Properties`, `Lifecycle`, protocol or base-type sections, `Public`; private methods in
  `private extension X` under `// MARK: - Private`; constants in `enum Constants` inside that extension; a blank line
  after the opening brace (:65-127).
- No access modifiers inside a `private extension` (:37-38). No namespace enums (:35-36). Comments say why, not what;
  use `///` only when the name is not enough (:42-43).
- A method that assembles something calls only named steps, using a shared vocabulary: `setUp…` → `style…`,
  `configure…`, `wire…Action`, `layOut…`; `make…` returns without adding. The `function_body_length` warning at 20
  lines means "split into steps", not "raise the limit" (:129-135, 137-153).
- `guard` with early exit; `[weak self]` only in stored closures (:125-127).
- Never `swiftlint:disable` without the user's consent. Do not write a rule in prose when `.swiftlint.yml` can express
  it, because the two copies drift apart (:31-34).
- Everything in the repo is in English: code, test names, UI text, commits (:39-41). Already covered by `.ai/rules.md:11`.
- Renaming: `git mv`, then a Python regex with `\b`. **`sed` on macOS has no `\b`, reports success and changes
  nothing.** Finish when `git ls-files -co --exclude-standard | xargs grep -n OldName` shows zero hits (:179-201).
- After a Bash edit (`sed`, a script), the lint hook does not run, so run `swiftlint lint --quiet` by hand (:15-16).
  The same applies to SebLolUtils' `scripts/lint-hook`.
- Tools you write never fail silently: say what happened, why, and the exact command that fixes it
  (R `.claude/rules/code.md:12`). This applies to `scripts/*` and to user-facing error text.
- **Skip**: T's module-prefix table and per-directory type-name lint rules (`.swiftlint.yml` `type_name_in_*`). They
  are tied to the ECS layers; revisit if SebLolUtils grows layer directories.

---

## 4. Handoff, ADR and work-status for multi-session agent work

### 4.1 Handoff block at the top of a work-status file — **adapt**
What R does: `docs/work-status.md` starts with `## Przekazanie sesji badań` ("research session handoff"): a summary
of the last session, the session id, what is running in the background, open questions for the user with their
status, and open items. It is overwritten (not appended) at the end of a session and at rotation, and capped at
6 KB. History lives in git only. It is followed by `## DO OBSERWACJI (otwarte)` ("to watch, open"), a table of open
observations, each with a condition for coming back to it; closed rows move out (R `CLAUDE.md:8-11`, ADR 0066:27-28).
The session-start command prints only that section (`CLAUDE.md:9`).
Why adapt: SebLolUtils is smaller. There are no roles, loops or tmux, so drop those fields.
How: add a `## Handoff` block at the top of `.ai/plan.md`, or a separate `.ai/work-status.md`:
```markdown
## Handoff (overwrite each session, ≤ 3 KB)
- Last session: <date>, <one-line result>; commits <short list>
- In progress / uncommitted: <paths + why>
- Waiting for the user: <question in plain words, with context>
- Next step: <one concrete action>
## Open observations
| Since | What | Come back when |
```
In `CLAUDE.md`, add: "Session start: read `## Handoff` in `.ai/plan.md`; at the end, overwrite it."

### 4.2 ADR format — **adapt**
What R does: one file per decision, `NNNN-title.md`, with Status (Proposed | Accepted | Superseded by NNNN |
Accepted, modified by NNNN), Date, Supersedes, Modifies, then Context, Decision, **Rejected**, Consequences,
Evidence. An accepted ADR is never edited except for its status; a change is a new ADR (R `docs/adr/README.md:1-36`;
example `0066-fixed-context-budget.md:1-59`). An index table is kept in step with the files by `tests/test_adr_index.py`.
Why adapt: `.ai/rules.md:21` already puts ADR entries at the end of `.ai/architecture.md`. Keep that while there are
fewer than about 10 entries, but use R's header fields and the **Rejected** section, which is the part future agents
need most. Move to `.ai/adr/NNNN-*.md` later, if the list grows.
```markdown
### ADR-003 (2026-12-10): Core stays nonisolated
- Status: Accepted | Modifies: ADR-001 (isolation)
- Context: … - Decision: … - Rejected: … (why) - Consequences: …
```

### 4.3 Fixed-context budget — **adapt**
What R does: `tests/test_context_budget.py:9-30` fails when `CLAUDE.md` grows past 7.5 KB or the memory index past 35
lines. ADR 0066:34-38 gives a "where does a new rule go" tree: checkable by code → hook or test (one sentence in
CLAUDE.md at most); a decision with alternatives → ADR; needed only for certain files → `.claude/rules`; a procedure
→ skill; state → handoff block.
How: put a check in `scripts/check.sh`, not a Swift test, because a unit test reading repo files is not a pure unit:
`[ "$(wc -c < CLAUDE.md)" -le 3000 ] || fail "CLAUDE.md > 3000 B: move text to .ai/ or .claude/rules"`.
Copy the tree as three lines into `.ai/README.md`.

### 4.4 Verification by fresh agents, one sceptic, different models — **adapt** (rule 9 already exists)
What R learned: narrowed re-review rounds said "yes" while three fresh agents found real defects present since round 1
(R `.claude/hooks/machinery-verify-guard.py:5-8`, ADR 0065). Three agents of the same model behave like one, so R
uses judges on three different models (ADR 0071:9, 18). Each verdict is recorded as JSON with `role`, `model`,
`verdict`, `fresh` and `source`, plus `files` with sha256 (`docs/verifications/*.json`), and a hook blocks the commit
without it.
How: skip the hook and JSON. In `.ai/reviews/<milestone>.md`, start with a table (`role | model | fresh | verdict |
caught`) and require reviewers who did not take part in authoring. After fixes, the final round uses new agents, not
the same ones re-reading only the diff. Add "different models when possible" to `.ai/rules.md:18`.

### 4.5 Communication with the user — **adopt**
What: say every point in plain words with context (what it is, where it came from, why it matters, what changes).
No bare IDs: description first, number in parentheses at the end (R `CLAUDE.md:25-30`). Agent reports ≤ ~1.5k
characters with `path:line`; do not read raw agent output whole, only grep it with a limit (`CLAUDE.md:77-79`).
The second part is already in `.ai/rules.md:16-17`.
How: add two lines to `CLAUDE.md` under "Working with the user".

### 4.6 `git add -A` guard hook — **adapt (optional)**
What: R's `research-guard.py:14, 43, 145-147` blocks `git add -A`, `--all`, `.` and `$(…)` in Bash (PreToolUse).
How: about a 10-line bash `PreToolUse` hook (matcher `Bash`) that greps `tool_input.command` for
`git add (-A|--all|\.( |$)|-u)` and exits 2 with "use explicit paths (`.ai/rules.md` rule 7)". Add it only if an agent
actually breaks the rule; until then the rule text is enough.

---

## 5. CI and check scripts

### 5.1 `scripts/check.sh` (named in CLAUDE.md but missing) — **adopt**
T has no CI and no scripts: it lints in an Xcode build phase and builds through an MCP server
(G/swift-style/GUIDE.md:205-209). R runs `uv run pytest`. So this is new:
```bash
#!/usr/bin/env bash
# check.sh: lint (fix + strict), build, test with the 0.04 s per-test gate. Same command locally and in CI.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
fail() { echo "check.sh: $*" >&2; exit 1; }
command -v swiftlint >/dev/null || fail "swiftlint missing: brew install swiftlint"
[ -n "${CI:-}" ] || swiftlint lint --fix --quiet
swiftlint lint --strict --quiet
[ "$(wc -c < CLAUDE.md)" -le 3000 ] || fail "CLAUDE.md over 3000 B: move text to .ai/ or .claude/rules"
swift build
mkdir -p build
swift test --no-parallel --xunit-output build/tests.xml
scripts/test-time-gate build/tests-swift-testing.xml --debt Tests/slow_tests_debt.txt
```
Notes: in CI, do not run `--fix` (it would hide violations); `--strict` catches them. If XCTest is ever added,
`swift test --parallel --xunit-output` writes its rows to `build/tests.xml`; pass both files to the gate.

### 5.2 GitHub Actions — **adopt**
`.github/workflows/check.yml`: on `push` and `pull_request` to `main`, `runs-on` a macOS image whose Xcode ships Swift
≥ 6.2 (needed for `.defaultIsolation`; check the image's Xcode list and pin it with
`sudo xcode-select -s /Applications/Xcode_<ver>.app`), `brew install swiftlint`, then `scripts/check.sh`. Upload
`build/tests-swift-testing.xml` as an artifact so a slow test can be seen without re-running.

### 5.3 Test plan, XcodeGen, Packages/ split — **skip**
T's `project.yml` (XcodeGen), `.xctestplan` and multi-package `Packages/` exist for an iOS app with a Demo target and
UI tests. SwiftPM alone with three targets (App, Core, System) plus test targets covers SebLolUtils, and
`swift test` needs no test plan.

### 5.4 Session scratchpad and close-session skill — **skip**
T's `.bundy/agent-work/scratchpads/sessions/` and the `bundy-close-session` skill
(`../ios-game-template-app/.bundy/README.md` "Sesja" section) duplicate 4.1 for this size of repo.
