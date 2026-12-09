# Tech stack research (M0)

Date: 2026-12-09. Machine: macOS 26.7, Apple Silicon, Xcode 27.0 (27A266a), Swift 6.4.
Everything marked **verified** was run locally in a scratch package (not in this repo).

## Decisions at a glance

| Topic | Decision |
|---|---|
| Min macOS | **14.0** (gives `@Observable`, `SettingsLink`, `openSettings`. `MenuBarExtra` and `SMAppService` need only 13) |
| Layout | **Pure SwiftPM**: `AppCore` library (pure logic, no AppKit) + `SebLolUtils` executable (SwiftUI/AppKit adapters) + `AppCoreTests`. Script wraps the binary into `.app`. No Xcode project, no XcodeGen/Tuist |
| Tests | **Swift Testing only**, no XCTest. Gate script reads the xUnit report and fails any test > 0.04 s |
| Concurrency | Swift 6 language mode. App target `defaultIsolation(MainActor.self)`. Core is nonisolated value types + pure reducer that returns effects. Side effects go through `Sendable` protocols. Time is passed in as values or an injected clock |
| Game detection | `NSWorkspace.notificationCenter` didLaunch/didTerminate + initial `runningApplications` snapshot |
| Launch at login | `SMAppService.mainApp`, off by default, reconciled on every launch |
| CI | GitHub Actions `xcode-27` runner (macOS 27, Xcode 27.x), gate + bundle + artifact. Release = ad-hoc signed universal zip on GitHub Releases |

## 1. Project layout: SwiftPM vs Xcode project

**Recommendation: pure SwiftPM + `scripts/bundle.sh`.**

- `swift test` on a SwiftPM package needs no app host, simulator or scheme. **Verified:** clean build + tests take about 6 s. An incremental `swift test` takes about 0.8 s wall time. With an Xcode project, `xcodebuild test` adds scheme resolution, an app-hosted test bundle and an xcresult. It is several times slower (not measured here) and gives no per-test durations without `xcresulttool`.
- The project is one text file (`Package.swift`) and diffs well for agents, so there are no pbxproj conflicts. XcodeGen/Tuist would add a tool dependency and only save us the ~40-line bundle script.
- You can still open `Package.swift` in Xcode to debug and preview.
- What you lose: no asset catalogs or entitlements editor (we need neither, because the app is not sandboxed and uses an SF Symbol icon), and no Xcode archive/notarize UI (a script can do this later with `notarytool`).
- **Verified:** a SwiftPM executable using SwiftUI `MenuBarExtra` + `ServiceManagement` builds universal (arm64 + x86_64), gets wrapped into `.app` with `LSUIElement`, is ad-hoc signed, passes `codesign --verify --strict`, launches via `open`, shows the menu bar item, and quits through `osascript 'quit app id …'`. The zip is about 24 KB and the app about 176 KB.
- **Pitfall found (verified):** the default SwiftPM build system in Swift 6.4 (`swiftbuild`) stamps the binary with `sdk 14.0` (the deployment target) instead of the real SDK (27.0). The deprecated `--build-system native` stamps `sdk 27.0`. With an old SDK stamp, macOS applies "linked-on-or-before" compatibility behaviour (for example the pre-Tahoe look). The bundle script fixes this with `vtool -set-build-version macos 14.0 $(xcrun --show-sdk-version) -replace` before signing. **Verified:** after this the app re-signs, verifies and launches. Watch SwiftPM releases and drop the workaround once it is fixed.
- Intel: macOS 26 is the last Intel release, so users on macOS 14–26 can be on Intel. Ship universal for now (it costs one flag). Xcode 27 warns that x86_64 is deprecated.

### Package.swift sketch (verified to compile and test)

```swift
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "SebLolUtils",
  platforms: [.macOS(.v14)],
  products: [.executable(name: "SebLolUtils", targets: ["SebLolUtils"])],
  targets: [
    // Pure logic: state machines, restore journal, policies. Imports Foundation only, never AppKit.
    .target(
      name: "AppCore",
      swiftSettings: [
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableUpcomingFeature("InferIsolatedConformances"),
      ]),
    // SwiftUI MenuBarExtra + thin adapters (NSWorkspace, IOKit/HID prefs, SMAppService, UserDefaults).
    .executableTarget(
      name: "SebLolUtils",
      dependencies: ["AppCore"],
      swiftSettings: [.defaultIsolation(MainActor.self)]),
    .testTarget(name: "AppCoreTests", dependencies: ["AppCore"]),
  ]
)
```

Testable seams live in `AppCore`. The executable target holds only code that is too thin to be worth testing (adapters calling one system API each).

### scripts/bundle.sh sketch (verified)

```bash
#!/bin/bash
# Builds dist/SebLolUtils.app (+ zip) from the SwiftPM executable. Usage: scripts/bundle.sh [version]
set -euo pipefail
VERSION="${1:-0.0.0-dev}"
APP_NAME="SebLolUtils"
BUNDLE_ID="${BUNDLE_ID:-io.github.swojtyna.SebLolUtils}"
OUT="${OUT:-dist}"; APP="$OUT/$APP_NAME.app"
ARCHS=(--arch arm64 --arch x86_64)

swift build -c release "${ARCHS[@]}"
BIN="$(swift build -c release "${ARCHS[@]}" --show-bin-path)/$APP_NAME"

rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$APP_NAME"
# Workaround: swiftbuild stamps sdk = deployment target; restore the real SDK version.
vtool -set-build-version macos 14.0 "$(xcrun --show-sdk-version)" -replace \
  -output "$APP/Contents/MacOS/$APP_NAME" "$APP/Contents/MacOS/$APP_NAME"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleName</key><string>$APP_NAME</string>
  <key>CFBundleExecutable</key><string>$APP_NAME</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
plutil -lint "$APP/Contents/Info.plist" >/dev/null
codesign --force --sign - --options runtime --timestamp=none "$APP"   # ad-hoc
codesign --verify --strict --verbose=2 "$APP"
( cd "$OUT" && ditto -c -k --keepParent "$APP_NAME.app" "$APP_NAME-$VERSION.zip" )
```

If you use `vtool -output` with the same path and it complains, write to `$BIN.tmp` and `mv` it. (Verified: `-output X.new` then `mv`.)

## 2. Testing

**Swift Testing only.** Reasons (all verified):

- `swift test --xunit-output junit.xml` writes **precise per-test times for Swift Testing** (in-process). With XCTest present the Swift Testing report goes to `junit-swift-testing.xml`. With `--disable-xctest` it goes to the path you give.
- XCTest writes xUnit only with `--parallel`, and then each test runs in its own process. A trivial `XCTAssertEqual` was reported as **0.102 s**, so that report is useless for a 0.04 s gate.
- Measured overhead: a trivial `@Test` takes **0.0001–0.0003 s**, and 20 parameterized cases take 0.0004 s in total. The limit leaves plenty of headroom.
- The duration **includes suite `init` and `deinit`** (verified: a 50 ms sleep in either makes the test report about 0.055 s). This matches the rule (setup + test + teardown).
- A parameterized test shows up as **one** `<testcase>` with the summed time of all its arguments. That is stricter than the rule, which is acceptable. Keep argument lists small.
- Swift Testing's `.timeLimit` trait has minute granularity, so it cannot enforce 0.04 s. The gate has to read the report.
- Swift Testing runs tests in parallel in-process by default. Durations are wall time, so a loaded CI VM inflates them. If CI flakes on borderline tests, fix the test (that is the point of the rule). Do not raise the limit.
- Hidden alternative: `swift test --event-stream-output-path ev.jsonl --event-stream-version 0` gives JSON events per test case (verified that it writes the file). Use it only if per-argument timing is ever needed.

### scripts/test-gate.sh (verified: exits 1 with three slow tests listed, exits 0 when they are skipped)

```bash
#!/bin/bash
# Runs unit tests; fails if any test (init + body + deinit) exceeds TEST_TIME_LIMIT seconds (default 0.04).
set -euo pipefail
export LC_ALL=C   # REQUIRED: under pl_PL awk parses "0.065" as 0 (decimal comma) and the gate silently passes
LIMIT="${TEST_TIME_LIMIT:-0.04}"
OUT="${TMPDIR:-/tmp}/seblolutils-tests"; mkdir -p "$OUT"; rm -f "$OUT"/*.xml
swift test --disable-xctest --xunit-output "$OUT/junit.xml" "$@"
XML="$OUT/junit-swift-testing.xml"; [ -s "$XML" ] || XML="$OUT/junit.xml"
[ -s "$XML" ] || { echo "test-gate: no Swift Testing report" >&2; exit 1; }
awk -v limit="$LIMIT" '
  /<testcase / {
    n++
    match($0, /classname="[^"]*"/); cls = substr($0, RSTART+11, RLENGTH-12)
    match($0, / name="[^"]*"/);     nm  = substr($0, RSTART+7,  RLENGTH-8)
    match($0, /time="[^"]*"/);      t   = substr($0, RSTART+6,  RLENGTH-7) + 0   # handles 9.5e-05
    if (t > limit) { printf "SLOW %.4fs  %s.%s\n", t, cls, nm; bad++ }
  }
  END {
    if (n == 0) { print "test-gate: report has no test cases"; exit 1 }
    printf "test-gate: %d tests, %d over %ss\n", n, bad+0, limit
    exit bad > 0
  }' "$XML"
```

Notes:
- The locale bug was hit for real on this Mac. `xmllint --xpath '//testcase[number(@time)>0.04]'` also works, but it turns `9.5792e-05` into NaN, which is harmless but fragile. awk with `LC_ALL=C` is simpler.
- The script forwards args (`--filter`, `--skip`). The gate fails if the report is empty, so a broken test discovery cannot pass.

## 3. Concurrency / architecture (keep it small)

```
AppCore (nonisolated, Sendable values, no AppKit)
  GameState: enum { idle, lobby, match }        // derived from a Set<String> of running bundle ids
  reduce(state, event) -> (state, [Effect])     // pure; events: appsChanged, toggle(feature,on), appWillQuit, launched(journal)
  Effect: enum { applyRawMouse, restoreMouse(original), lockCursor, unlockCursor, setLoginItem(Bool), ... }
  RestoreJournal: Codable { feature -> original value }   // pure encode/decode + decisions
  Protocols: PointerSettings, CursorLock, LoginItem, JournalStore, Workspace (all Sendable)

SebLolUtils (default MainActor)
  @Observable AppModel: holds state, feeds events into reduce, runs effects via adapters
  Adapters: NSWorkspaceWorkspace, HIDPointerSettings, SMAppServiceLoginItem, UserDefaultsJournalStore
  MenuBarExtra UI binds to AppModel
```

- **The reducer returns effects instead of doing them.** Tests are plain `#expect(reduce(...) == ...)` calls that take microseconds. Rule 3 (restore after crash) becomes a pure function `launchEffects(journal:) -> [Effect]`, tested directly.
- **Write-ahead journal:** save the original value to the journal *before* changing a system setting, and clear it *after* restoring. On launch, any journal entry means the app crashed, so restore it. Also restore on `NSApplication.willTerminate`, game end and toggle off.
- **No actors needed.** All mutable state lives on the main actor (`defaultIsolation`). Adapters are `Sendable` structs or `final class`es that call system APIs synchronously. Only long work (for example network probes in diagnostics) uses `@concurrent` functions or a `Task`.
- **Time:** prefer passing `now: ContinuousClock.Instant` / `Date` into pure functions. For timers (debounce, "restore N s after match end"), inject `any Clock<Duration>`. The stdlib has no manual clock, so add a ~30-line `TestClock` in the test target, or use `swift-clocks` from Point-Free (a dependency, avoid unless needed). Never sleep in tests.
- Swift 6 language mode comes with tools-version 6.x, so strict concurrency is on. `NonisolatedNonsendingByDefault` makes async functions in core run on the caller's actor (fewer `Sendable` errors). Verified that these settings compile with Swift 6.4.

## 4. Game detection

Read-only inspection of `/Applications/League of Legends.app` (patch 16.24) and `lsappinfo list`, verified:

| Bundle id | Path inside `League of Legends.app/Contents/LoL/` | LSUIElement | lsappinfo type | Meaning |
|---|---|---|---|---|
| `com.riotgames.leagueoflegends` | outer wrapper (launches LeagueClient) | – | – | launcher only |
| `com.riotgames.LeagueofLegends.LeagueClient` | `LeagueClient.app` | **1** | UIElement | background client process |
| `com.riotgames.LeagueofLegends.LeagueClientUx` | `League of Legends.app` | 0 | **Foreground** | lobby UI ✔ |
| `com.riotgames.LeagueofLegends.LeagueClientUxHelper` | `…/Frameworks/LeagueClientUx Helper.app` | – | UIElement | CEF helper |
| `com.riotgames.LeagueofLegends.GameClient` | `Game/LeagueofLegends.app` | 0 | Foreground (regular app) | match ✔ |
| `com.riotgames.RiotGames.RiotClient` | `/Users/Shared/Riot Games/Riot Client.app` | | | Riot launcher |

- Apple docs: *"The system doesn't post this notification for background apps or for apps that have the LSUIElement key… use key-value observing to monitor … runningApplications"* ([didLaunchApplicationNotification](https://developer.apple.com/documentation/appkit/nsworkspace/didlaunchapplicationnotification)). **Verified:** launching our own LSUIElement app produced only KVO changes and no didLaunch notification.
- Both ids we care about (`GameClient`, `LeagueClientUx`) are regular apps (LSUIElement 0, GameClient also has `LSApplicationCategoryType = games`), so **didLaunch/didTerminate do fire for them**. A real match launch was not observed in this session (no game started). Confirm once by hand in M1.
- Recommended code: subscribe to `NSWorkspace.shared.notificationCenter` didLaunch/didTerminate, filter by bundle id, and turn that into `appsChanged(Set<String>)`. On startup (and after `didWakeNotification`) read `runningApplications` once, because the app may start mid-match. KVO on `runningApplications` is a fallback that also covers LSUIElement apps, but it is noisier. The `NSWorkspace.DidLaunchApplicationMessage` async API needs macOS 26, so we cannot use it with min 14.
- Match bundle ids exactly, never by path. Users install to different places (rule 4).
- Detection is passive process-list observation. It never touches the game (rule 2).

## 5. Launch at login (SMAppService.mainApp)

- Available on macOS 13+. **Verified with our ad-hoc signed scratch app:** `status` went notFound(3) → `register()` → enabled(1) → `unregister()` → notRegistered(0). No user approval prompt was needed. macOS shows a "Login item added" notification.
- An ad-hoc signature has no Team ID, so the designated requirement is the cdhash, which changes with every build. After an update the stored item can show as stale or not registered. **Reconcile on every launch:** if the user's preference is on and `status != .enabled`, call `register()`. If the preference is off and the item is registered, call `unregister()`. If the status is `.requiresApproval`, show a button that calls `SMAppService.openSystemSettingsLoginItems()`.
- Show the toggle from `status`, not from a cached bool (the user can remove the item in System Settings).
- **Avoiding a Cataclysm-style leftover background item:** (a) launch at login is off by default (rule 3). (b) Turning it off calls `unregister()`. (c) Add a menu item "Uninstall…" that unregisters, restores all journaled settings, clears defaults, then reveals the app in Finder for the user to trash. (d) The README says: turn off "Launch at login" before deleting. (e) Use only `mainApp`: no LaunchAgent plist, helper or daemon, so there is nothing else to leave behind. A removed app's mainApp entry is harmless (BTM cannot launch a missing bundle), but it stays visible in Login Items until macOS prunes it. Last resort for users: `sfltool resetbtm` (resets all items, so it is heavy). Don't recommend it by default.
- Move the app to `/Applications` before registering. App Translocation (quarantined app run from Downloads) gives a random path, and registering from there is fragile. Detect it with `Bundle.main.bundlePath.contains("/AppTranslocation/")` and ask the user to move the app.

## 6. CI and release

- Runners ([runner-images README](https://github.com/actions/runner-images/blob/main/README.md), checked 2026-12-09): `macos-26` / `macos-latest` = macOS 26.7, **Xcode 26.6 default** (no Xcode 27). **`xcode-27`** = macOS 27.0.1, Xcode 27.0 / 27.1 (default) / 27.2 ([readme](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)). Use `xcode-27` and select `Xcode_27.0.app` to match local Swift 6.4 exactly, or accept the 27.1 default.
- Caching: the package has no dependencies and a clean build + tests take about 6 s, so **don't cache `.build`**. Restoring the cache would cost about as much as it saves. If dependencies are added later, cache `.build` keyed on `hashFiles('Package.resolved')` + Xcode version.

```yaml
# .github/workflows/ci.yml
name: CI
on: { push: { branches: [main] }, pull_request: {} , workflow_dispatch: {} }
jobs:
  test-and-bundle:
    runs-on: xcode-27
    timeout-minutes: 15
    env: { TMPDIR: "${{ runner.temp }}/" }
    steps:
      - uses: actions/checkout@v5
      - run: sudo xcode-select -s /Applications/Xcode_27.0.app && swift --version
      - name: Unit tests + 0.04 s gate
        run: scripts/test-gate.sh
      - name: Upload test report
        if: always()
        uses: actions/upload-artifact@v4
        with: { name: junit, path: "${{ runner.temp }}/seblolutils-tests/*.xml", if-no-files-found: ignore }
      - name: Build .app
        run: scripts/bundle.sh "0.0.0-${GITHUB_SHA::7}"
      - uses: actions/upload-artifact@v4
        with: { name: SebLolUtils-app, path: dist/*.zip }
```

```yaml
# .github/workflows/release.yml: on tag v*
on: { push: { tags: ["v*"] } }
permissions: { contents: write }
jobs:
  release:
    runs-on: xcode-27
    steps:
      - uses: actions/checkout@v5
      - run: sudo xcode-select -s /Applications/Xcode_27.0.app
      - run: scripts/test-gate.sh
      - run: scripts/bundle.sh "${GITHUB_REF_NAME#v}"
      - run: gh release create "$GITHUB_REF_NAME" dist/*.zip --generate-notes
        env: { GH_TOKEN: "${{ github.token }}" }
```

- **Ad-hoc signed downloads are quarantined.** Since macOS 15 the Finder right-click → Open bypass is gone: users must use System Settings → Privacy & Security → "Open Anyway", or run `xattr -dr com.apple.quarantine SebLolUtils.app`. Document this in the README with screenshots.
- **Homebrew:** Homebrew 5 removed or deprecated `--no-quarantine`, and official homebrew/cask is disabling casks that fail Gatekeeper (2026-09-01, per [Acceptable Casks](https://docs.brew.sh/Acceptable-Casks) and cask issue #248381). A personal tap still works, but users hit the same Gatekeeper dialog. A smooth `brew install --cask` needs **Developer ID signing + notarization** (USD 99/yr). The scripts stay the same except for `codesign --sign "Developer ID Application: …"` and `xcrun notarytool submit --wait` + `stapler staple`. Decide before 1.0.

## Open items for M1
- Watch a real match launch once to confirm the GameClient didLaunch/didTerminate fire (expected from LSUIElement=0 / Foreground).
- Pick the bundle id (placeholder `io.github.swojtyna.SebLolUtils`). Changing it later orphans user defaults and the login item.
- Re-check the `vtool` SDK-stamp workaround on each Swift release.
